#!/bin/sh
APP_HOME=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ -z "$JAVA_HOME" ]; then
  for candidate in "/c/Android/jdk21" "/c/Program Files/Android/Android Studio/jbr" "$LOCALAPPDATA/Programs/Android Studio/jbr"; do
    if [ -x "$candidate/bin/java.exe" ]; then JAVA_HOME="$candidate"; break; fi
  done
fi
exec "$JAVA_HOME/bin/java" -classpath "$APP_HOME/gradle/wrapper/*" org.gradle.wrapper.GradleWrapperMain "$@"
