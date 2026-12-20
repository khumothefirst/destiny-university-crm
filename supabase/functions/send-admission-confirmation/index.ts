import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function respond(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function escapeHtml(value: string) {
  return value.replace(/[&<>"']/g, (character) => ({
    "&": "&amp;",
    "<": "&lt;",
    ">": "&gt;",
    '"': "&quot;",
    "'": "&#39;",
  })[character]!);
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (request.method !== "POST") return respond({ error: "Method not allowed." }, 405);

  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return respond({ error: "Administrator sign-in is required." }, 401);
  }

  const projectUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const resendApiKey = Deno.env.get("RESEND_API_KEY");
  const fromEmail = Deno.env.get("ADMISSIONS_FROM_EMAIL");
  if (!projectUrl || !anonKey || !serviceRoleKey || !resendApiKey || !fromEmail) {
    return respond({ error: "Admission email delivery is not configured on the server." }, 500);
  }

  let body: { requestId?: unknown };
  try {
    body = await request.json();
  } catch {
    return respond({ error: "A valid JSON request body is required." }, 400);
  }
  if (typeof body.requestId !== "string" || !/^[0-9a-f-]{36}$/i.test(body.requestId)) {
    return respond({ error: "A valid registration request ID is required." }, 400);
  }

  const userClient = createClient(projectUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData.user) return respond({ error: "Administrator sign-in is invalid or expired." }, 401);

  const adminClient = createClient(projectUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: profile, error: profileError } = await adminClient
    .from("profiles")
    .select("role")
    .eq("id", userData.user.id)
    .single();
  if (profileError) return respond({ error: "Could not verify administrator permissions." }, 500);
  if (profile.role !== "admin") return respond({ error: "Administrator access is required." }, 403);

  const { data: application, error: applicationError } = await adminClient
    .from("student_registration_requests")
    .select("id,email,name,student_id,course_name,saqa_id,nqf_level,credits,duration,start_date,status,confirmation_email_sent_at")
    .eq("id", body.requestId)
    .single();
  if (applicationError) return respond({ error: "Could not load the registration application." }, 500);
  if (application.status !== "approved" || !application.start_date) {
    return respond({ error: "Only approved applications with a start date can receive a confirmation." }, 409);
  }
  if (application.confirmation_email_sent_at) {
    return respond({ sent: true, alreadySent: true });
  }

  const startDate = new Date(`${application.start_date}T12:00:00`).toLocaleDateString("en-ZA", {
    day: "numeric",
    month: "long",
    year: "numeric",
  });
  const fields = [
    ["Course", application.course_name],
    ["SAQA ID", application.saqa_id || "Not provided"],
    ["NQF level", application.nqf_level ? `NQF ${application.nqf_level}` : "Not provided"],
    ["Student number", application.student_id],
    ["Credits", String(application.credits)],
    ["Duration", application.duration],
    ["Start date", startDate],
  ];
  const text = [
    `Dear ${application.name},`,
    "",
    "Your application to Destiny University has been approved.",
    ...fields.map(([label, value]) => `${label}: ${value}`),
    "",
    "We look forward to welcoming you.",
  ].join("\n");
  const html = `<p>Dear ${escapeHtml(application.name)},</p><p>Your application to Destiny University has been approved.</p><table>${fields.map(([label, value]) => `<tr><th align="left">${escapeHtml(label)}</th><td>${escapeHtml(value)}</td></tr>`).join("")}</table><p>We look forward to welcoming you.</p>`;
  const emailResponse = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${resendApiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      from: fromEmail,
      to: [application.email],
      subject: "Your Destiny University admission confirmation",
      text,
      html,
    }),
  });
  if (!emailResponse.ok) {
    return respond({ error: `Email provider rejected the confirmation (${emailResponse.status}).` }, 502);
  }

  const { error: updateError } = await adminClient
    .from("student_registration_requests")
    .update({ confirmation_email_sent_at: new Date().toISOString() })
    .eq("id", application.id)
    .is("confirmation_email_sent_at", null);
  if (updateError) return respond({ error: "Email was accepted, but its delivery record could not be saved." }, 500);

  return respond({ sent: true });
});
