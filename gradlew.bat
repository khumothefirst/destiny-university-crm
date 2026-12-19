@rem Copyright 2015 the original author or authors.
@rem Licensed under the Apache License, Version 2.0.
@if "%DEBUG%"=="" @echo off
@rem Set local scope for the variables with windows NT shell
if "%OS%"=="Windows_NT" setlocal

set DIRNAME=%~dp0
if "%DIRNAME%"=="" set DIRNAME=.
set APP_BASE_NAME=%~n0
set APP_HOME=%DIRNAME%

@rem Resolve Gradle Java
if not defined JAVA_HOME if exist "C:\Android\jdk21\bin\java.exe" set "JAVA_HOME=C:\Android\jdk21"
if not defined JAVA_HOME if exist "%LOCALAPPDATA%\Programs\Android Studio\jbr\bin\java.exe" set "JAVA_HOME=%LOCALAPPDATA%\Programs\Android Studio\jbr"
if not defined JAVA_HOME if exist "C:\Program Files\Android\Android Studio\jbr\bin\java.exe" set "JAVA_HOME=C:\Program Files\Android\Android Studio\jbr"
if not defined JAVA_HOME for /f "delims=" %%i in ('where java 2^>nul') do set "JAVA_HOME=%%~dpi"
if exist "%JAVA_HOME%\bin\java.exe" goto execute

echo ERROR: JAVA_HOME is not set and no Java command could be found.
exit /b 1

:execute
set JAVA_EXE=%JAVA_HOME%\bin\java.exe
"%JAVA_EXE%" -classpath "%APP_HOME%\gradle\wrapper\*" org.gradle.wrapper.GradleWrapperMain %*
