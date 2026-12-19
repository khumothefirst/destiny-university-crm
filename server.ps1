$ErrorActionPreference = 'Stop'
$script:Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:Port = 8766

function Write-Response {
    param(
        [System.Net.HttpListenerContext]$Context,
        [byte[]]$Bytes,
        [string]$ContentType,
        [int]$StatusCode = 200
    )

    $Context.Response.StatusCode = $StatusCode
    $Context.Response.ContentType = $ContentType
    $Context.Response.Headers['X-Content-Type-Options'] = 'nosniff'
    $Context.Response.Headers['Cache-Control'] = 'no-store'
    $Context.Response.ContentLength64 = $Bytes.Length
    $Context.Response.OutputStream.Write($Bytes, 0, $Bytes.Length)
    $Context.Response.Close()
}

function Handle-Request {
    param([System.Net.HttpListenerContext]$Context)

    $method = $Context.Request.HttpMethod.ToUpperInvariant()
    $path = [Uri]::UnescapeDataString($Context.Request.Url.AbsolutePath)

    if ($path -eq '/api/health' -and $method -eq 'GET') {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('{"status":"ok"}')
        Write-Response -Context $Context -Bytes $bytes -ContentType 'application/json; charset=utf-8'
        return
    }

    if ($method -ne 'GET') {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('Method not allowed.')
        Write-Response -Context $Context -Bytes $bytes -ContentType 'text/plain; charset=utf-8' -StatusCode 405
        return
    }

    if ($path -eq '/') { $path = '/index.html' }
    if ($path -notin @('/index.html', '/Logo-II.png')) {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('Not found.')
        Write-Response -Context $Context -Bytes $bytes -ContentType 'text/plain; charset=utf-8' -StatusCode 404
        return
    }

    $fileName = [System.IO.Path]::GetFileName($path)
    $filePath = Join-Path $script:Root $fileName
    if (-not (Test-Path -LiteralPath $filePath -PathType Leaf)) {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('Not found.')
        Write-Response -Context $Context -Bytes $bytes -ContentType 'text/plain; charset=utf-8' -StatusCode 404
        return
    }

    $contentType = if ($fileName -eq 'index.html') { 'text/html; charset=utf-8' } else { 'image/png' }
    Write-Response -Context $Context -Bytes ([System.IO.File]::ReadAllBytes($filePath)) -ContentType $contentType
}

$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://127.0.0.1:$script:Port/")
try {
    $listener.Start()
}
catch {
    Write-Error "Could not start the local file server on port $script:Port. $($_.Exception.Message)"
    exit 1
}

Write-Host "Destiny University CRM is running at http://127.0.0.1:$script:Port/"
Write-Host 'Authentication and records are managed by Supabase.'
try {
    while ($listener.IsListening) {
        try {
            $context = $listener.GetContext()
            try {
                Handle-Request -Context $context
            }
            catch {
                Write-Warning "Request failed: $($_.Exception.Message)"
                try {
                    if ($context.Response.OutputStream.CanWrite) {
                        $bytes = [System.Text.Encoding]::UTF8.GetBytes('Server error.')
                        Write-Response -Context $context -Bytes $bytes -ContentType 'text/plain; charset=utf-8' -StatusCode 500
                    }
                }
                catch {
                    $context.Response.Close()
                }
            }
        }
        catch [System.Net.HttpListenerException] {
            break
        }
    }
}
finally {
    if ($listener.IsListening) { $listener.Stop() }
    $listener.Close()
}
