@echo off
setlocal EnableExtensions EnableDelayedExpansion

rem ===== Runtime Config (edit here only) =====
set "CFG_DB_HOST=localhost"
set "CFG_DB_PORT=5432"
set "CFG_DB_NAME=lms_quiz_db"
set "CFG_DB_USER=postgres"
set "CFG_DB_PASSWORD=Jaipur@01"
set "CFG_JWT_SECRET_BASE64=VGhpc0lzQVN0cm9uZ0xvbmclMjU2Qml0S2V5Rm9yTG1zQXBwISE="
set "CFG_SSO_CLIENT_SECRET=change-me-local"

set "PORT_FRONTEND=3000"
set "PORT_BACKEND=8080"
set "PORT_CONTA=8082"
set "PORT_CATALOG=8083"
set "PORT_LEARNING=8084"
set "PORT_ASSESSMENT=8085"
set "PORT_AUDIT=8086"
set "PORT_REPORTING=8087"
set "PORT_USER_ACCESS=8088"
set "PORT_SEARCH=8089"

set "ROOT=%~dp0"
set "BACKEND_DIR=%ROOT%backend"
set "FRONTEND_DIR=%ROOT%frontend"
set "SERVICES_DIR=%ROOT%services"
set "CONTA_DIR=%SERVICES_DIR%\ai-contassessment-service"
set "CATALOG_DIR=%SERVICES_DIR%\catalog-service"
set "LEARNING_DIR=%SERVICES_DIR%\learning-service"
set "ASSESSMENT_DIR=%SERVICES_DIR%\assessment-service"
set "AUDIT_DIR=%SERVICES_DIR%\audit-service"
set "REPORTING_DIR=%SERVICES_DIR%\reporting-service"
set "USER_ACCESS_DIR=%SERVICES_DIR%\user-access-service"
set "SEARCH_DIR=%SERVICES_DIR%\search-service"
set "MAVEN_LOCAL_REPO=%TEMP%\lms-m2repo"

set "DB_URL=jdbc:postgresql://%CFG_DB_HOST%:%CFG_DB_PORT%/%CFG_DB_NAME%"
set "DB_USER=%CFG_DB_USER%"
set "DB_PASSWORD=%CFG_DB_PASSWORD%"
set "JWT_SECRET_BASE64=%CFG_JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%CFG_SSO_CLIENT_SECRET%"

rem Backend -> remote microservice URLs (can override externally)
if "%CONTASSESSMENT_REMOTE_BASE_URL%"=="" set "CONTASSESSMENT_REMOTE_BASE_URL=http://localhost:%PORT_CONTA%"
if "%USER_ACCESS_REMOTE_BASE_URL%"=="" set "USER_ACCESS_REMOTE_BASE_URL=http://localhost:%PORT_USER_ACCESS%"
if "%CATALOG_REMOTE_BASE_URL%"=="" set "CATALOG_REMOTE_BASE_URL=http://localhost:%PORT_CATALOG%"
if "%LEARNING_REMOTE_BASE_URL%"=="" set "LEARNING_REMOTE_BASE_URL=http://localhost:%PORT_LEARNING%"
if "%ASSESSMENT_REMOTE_BASE_URL%"=="" set "ASSESSMENT_REMOTE_BASE_URL=http://localhost:%PORT_ASSESSMENT%"
if "%APP_SEARCH_REMOTE_BASE_URL%"=="" set "APP_SEARCH_REMOTE_BASE_URL=http://localhost:%PORT_SEARCH%"

if "%~1"=="" goto usage
if /I "%~1"=="start" goto start
if /I "%~1"=="start-silent" goto start_silent
if /I "%~1"=="stop" goto stop
if /I "%~1"=="restart" goto restart
if /I "%~1"=="restart-silent" goto restart_silent
if /I "%~1"=="build" goto build
if /I "%~1"=="status" goto status
if /I "%~1"=="_backend" goto start_backend
if /I "%~1"=="_frontend" goto start_frontend
if /I "%~1"=="_contassessment" goto start_contassessment
if /I "%~1"=="_catalog" goto start_catalog
if /I "%~1"=="_learning" goto start_learning
if /I "%~1"=="_assessment" goto start_assessment
if /I "%~1"=="_audit" goto start_audit
if /I "%~1"=="_reporting" goto start_reporting
if /I "%~1"=="_useraccess" goto start_useraccess
if /I "%~1"=="_search" goto start_search
goto usage

:start_silent
echo Starting LMS platform services silently in background...

call :ensure_maven_repo || exit /b 1
call :validate_dir "%BACKEND_DIR%\pom.xml" "Backend" || exit /b 1
call :validate_dir "%FRONTEND_DIR%\package.json" "Frontend" || exit /b 1
call :validate_dir "%CONTA_DIR%\pom.xml" "AI ContAssessment service" || exit /b 1
call :validate_dir "%CATALOG_DIR%\pom.xml" "Catalog service" || exit /b 1
call :validate_dir "%LEARNING_DIR%\pom.xml" "Learning service" || exit /b 1
call :validate_dir "%ASSESSMENT_DIR%\pom.xml" "Assessment service" || exit /b 1
call :validate_dir "%AUDIT_DIR%\pom.xml" "Audit service" || exit /b 1
call :validate_dir "%REPORTING_DIR%\pom.xml" "Reporting service" || exit /b 1
call :validate_dir "%USER_ACCESS_DIR%\pom.xml" "User Access service" || exit /b 1
call :validate_dir "%SEARCH_DIR%\pom.xml" "Search service" || exit /b 1

echo.
echo Step 1: Starting Frontend service silently...
if not exist "%ROOT%logs" mkdir "%ROOT%logs"
cd /d "%FRONTEND_DIR%"
set "PORT=%PORT_FRONTEND%"
start /B "" cmd /C "npm run start > "%ROOT%logs\frontend.log" 2>&1"
call :wait_for_service "Frontend" %PORT_FRONTEND% 60 || (
  echo Failed to start Frontend service within timeout.
  exit /b 1
)
echo Frontend service is ready!

echo.
echo Step 2: Starting Backend service silently...
cd /d "%BACKEND_DIR%"
set "PORT=%PORT_BACKEND%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\backend.log" 2>&1"
call :wait_for_service "Backend" %PORT_BACKEND% 60 || (
  echo Failed to start Backend service within timeout.
  exit /b 1
)
echo Backend service is ready!

echo.
echo Step 3: Starting all other microservices silently in parallel...
if not exist "%ROOT%logs" mkdir "%ROOT%logs"

cd /d "%CONTA_DIR%"
set "PORT=%PORT_CONTA%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\contassessment.log" 2>&1"

cd /d "%CATALOG_DIR%"
set "PORT=%PORT_CATALOG%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\catalog.log" 2>&1"

cd /d "%LEARNING_DIR%"
set "PORT=%PORT_LEARNING%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\learning.log" 2>&1"

cd /d "%ASSESSMENT_DIR%"
set "PORT=%PORT_ASSESSMENT%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\assessment.log" 2>&1"

cd /d "%AUDIT_DIR%"
set "PORT=%PORT_AUDIT%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\audit.log" 2>&1"

cd /d "%REPORTING_DIR%"
set "PORT=%PORT_REPORTING%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\reporting.log" 2>&1"

cd /d "%USER_ACCESS_DIR%"
set "PORT=%PORT_USER_ACCESS%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\useraccess.log" 2>&1"

cd /d "%SEARCH_DIR%"
set "PORT=%PORT_SEARCH%"
set "JWT_SECRET_BASE64=%JWT_SECRET_BASE64%"
set "SSO_CLIENT_SECRET=%SSO_CLIENT_SECRET%"
set "DB_PASSWORD=%DB_PASSWORD%"
start /B "" cmd /C "mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run > "%ROOT%logs\search.log" 2>&1"

echo All services are starting up silently in background...
echo.
echo Services launched:
echo   Frontend              http://localhost:%PORT_FRONTEND%
echo   Backend               http://localhost:%PORT_BACKEND%
echo   AI ContAssessment     http://localhost:%PORT_CONTA%
echo   Catalog               http://localhost:%PORT_CATALOG%
echo   Learning              http://localhost:%PORT_LEARNING%
echo   Assessment            http://localhost:%PORT_ASSESSMENT%
echo   Audit                 http://localhost:%PORT_AUDIT%
echo   Reporting             http://localhost:%PORT_REPORTING%
echo   User Access           http://localhost:%PORT_USER_ACCESS%
echo   Search                http://localhost:%PORT_SEARCH%
echo.
echo Logs directory:         %ROOT%logs\
echo.
echo Run: %~nx0 status
exit /b 0

:start
echo Starting LMS platform services in sequence...

call :ensure_maven_repo || exit /b 1
call :validate_dir "%BACKEND_DIR%\pom.xml" "Backend" || exit /b 1
call :validate_dir "%FRONTEND_DIR%\package.json" "Frontend" || exit /b 1
call :validate_dir "%CONTA_DIR%\pom.xml" "AI ContAssessment service" || exit /b 1
call :validate_dir "%CATALOG_DIR%\pom.xml" "Catalog service" || exit /b 1
call :validate_dir "%LEARNING_DIR%\pom.xml" "Learning service" || exit /b 1
call :validate_dir "%ASSESSMENT_DIR%\pom.xml" "Assessment service" || exit /b 1
call :validate_dir "%AUDIT_DIR%\pom.xml" "Audit service" || exit /b 1
call :validate_dir "%REPORTING_DIR%\pom.xml" "Reporting service" || exit /b 1
call :validate_dir "%USER_ACCESS_DIR%\pom.xml" "User Access service" || exit /b 1
call :validate_dir "%SEARCH_DIR%\pom.xml" "Search service" || exit /b 1

echo.
echo Step 1: Starting Frontend service...
start "LMS Frontend" cmd /k ""%~f0" _frontend"
call :wait_for_service "Frontend" %PORT_FRONTEND% 60 || (
  echo Failed to start Frontend service within timeout.
  exit /b 1
)
echo Frontend service is ready!

echo.
echo Step 2: Starting Backend service...
start "LMS Backend" cmd /k ""%~f0" _backend"
call :wait_for_service "Backend" %PORT_BACKEND% 60 || (
  echo Failed to start Backend service within timeout.
  exit /b 1
)
echo Backend service is ready!

echo.
echo Step 3: Starting all other microservices in parallel...
start "LMS AI ContAssessment" cmd /k ""%~f0" _contassessment"
start "LMS Catalog" cmd /k ""%~f0" _catalog"
start "LMS Learning" cmd /k ""%~f0" _learning"
start "LMS Assessment" cmd /k ""%~f0" _assessment"
start "LMS Audit" cmd /k ""%~f0" _audit"
start "LMS Reporting" cmd /k ""%~f0" _reporting"
start "LMS User Access" cmd /k ""%~f0" _useraccess"
start "LMS Search" cmd /k ""%~f0" _search"

echo All services are starting up...
echo.
echo Waiting for services to fully initialize...
timeout /t 5 >nul
echo Checking if Frontend is ready...
:check_frontend_ready
netstat -ano | findstr ":%PORT_FRONTEND%" | findstr "LISTENING" >nul
if errorlevel 1 (
  echo Frontend not ready yet, waiting...
  timeout /t 2 >nul
  goto check_frontend_ready
)
echo Frontend is ready!
echo.
echo Services launched:
echo   Frontend              http://localhost:%PORT_FRONTEND%
echo   Backend               http://localhost:%PORT_BACKEND%
echo   AI ContAssessment     http://localhost:%PORT_CONTA%
echo   Catalog               http://localhost:%PORT_CATALOG%
echo   Learning              http://localhost:%PORT_LEARNING%
echo   Assessment            http://localhost:%PORT_ASSESSMENT%
echo   Audit                 http://localhost:%PORT_AUDIT%
echo   Reporting             http://localhost:%PORT_REPORTING%
echo   User Access           http://localhost:%PORT_USER_ACCESS%
echo   Search                http://localhost:%PORT_SEARCH%
echo.
echo Run: %~nx0 status
exit /b 0

:stop
echo Stopping LMS platform services...

for %%P in (%PORT_FRONTEND% %PORT_BACKEND% %PORT_CONTA% %PORT_CATALOG% %PORT_LEARNING% %PORT_ASSESSMENT% %PORT_AUDIT% %PORT_REPORTING% %PORT_USER_ACCESS% %PORT_SEARCH%) do (
  call :kill_port %%P
)

powershell -NoProfile -Command ^
  "$root='%ROOT%'; Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -and ($_.Name -match 'java.exe|node.exe') -and ($_.CommandLine -like ('*' + $root + '*')) } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"

rem Close command windows that were opened by manage-servers.bat
powershell -NoProfile -Command ^
  "$scriptPath='%~f0'; Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -and ($_.Name -eq 'cmd.exe') -and ($_.CommandLine -like ('*' + $scriptPath + '*')) } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"

echo Stop command completed. All service windows should now be closed.
exit /b 0

:restart
call "%~f0" stop
timeout /t 2 >nul
call "%~f0" start
exit /b %ERRORLEVEL%

:restart_silent
call "%~f0" stop
timeout /t 2 >nul
call "%~f0" start-silent
exit /b %ERRORLEVEL%


:build
echo Building backend, frontend, and all services...
call :ensure_maven_repo || exit /b 1

call :build_maven "%BACKEND_DIR%" "Backend" || exit /b 1
call :build_maven "%CONTA_DIR%" "AI ContAssessment service" || exit /b 1
call :build_maven "%CATALOG_DIR%" "Catalog service" || exit /b 1
call :build_maven "%LEARNING_DIR%" "Learning service" || exit /b 1
call :build_maven "%ASSESSMENT_DIR%" "Assessment service" || exit /b 1
call :build_maven "%AUDIT_DIR%" "Audit service" || exit /b 1
call :build_maven "%REPORTING_DIR%" "Reporting service" || exit /b 1
call :build_maven "%USER_ACCESS_DIR%" "User Access service" || exit /b 1
call :build_maven "%SEARCH_DIR%" "Search service" || exit /b 1

call :build_frontend || exit /b 1

echo Build completed successfully.
exit /b 0

:status
echo.
echo ===== LMS Service Status =====
call :print_status "Frontend" %PORT_FRONTEND%
call :print_status "Backend" %PORT_BACKEND%
call :print_status "AI ContAssessment" %PORT_CONTA%
call :print_status "Catalog" %PORT_CATALOG%
call :print_status "Learning" %PORT_LEARNING%
call :print_status "Assessment" %PORT_ASSESSMENT%
call :print_status "Audit" %PORT_AUDIT%
call :print_status "Reporting" %PORT_REPORTING%
call :print_status "User Access" %PORT_USER_ACCESS%
call :print_status "Search" %PORT_SEARCH%
echo ==============================
echo.
exit /b 0

:usage
echo Usage:
echo   %~nx0 start         ^(Start services in sequence with visible windows^)
echo   %~nx0 start-silent ^(Start services silently in background^)
echo   %~nx0 stop          ^(Stop all services^)
echo   %~nx0 restart       ^(Stop then start everything with visible windows^)
echo   %~nx0 restart-silent ^(Stop then start everything silently^)
echo   %~nx0 build         ^(Build backend, frontend, and all microservices^)
echo   %~nx0 status        ^(Show which service ports are up^)
exit /b 1

:ensure_maven_repo
if not exist "%MAVEN_LOCAL_REPO%" mkdir "%MAVEN_LOCAL_REPO%"
if not exist "%MAVEN_LOCAL_REPO%" (
  echo Failed to create Maven local repo path: "%MAVEN_LOCAL_REPO%"
  exit /b 1
)
exit /b 0

:validate_dir
if not exist "%~1" (
  echo %~2 folder/file not found: "%~1"
  exit /b 1
)
exit /b 0

:build_maven
echo Building %~2 ...
pushd "%~1"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -q -DskipTests compile
if errorlevel 1 (
  popd
  echo %~2 build failed.
  exit /b 1
)
popd
exit /b 0

:build_frontend
echo Building Frontend ...
pushd "%FRONTEND_DIR%"
npm run build
if errorlevel 1 (
  popd
  echo Frontend build failed.
  exit /b 1
)
popd
exit /b 0

:wait_for_service
set "SVC_NAME=%~1"
set "SVC_PORT=%~2"
set "TIMEOUT_SECONDS=%~3"
set "ATTEMPTS=0"

echo Waiting for %SVC_NAME% to be ready on port %SVC_PORT%...

:wait_loop
set /a "ATTEMPTS+=1"
if %ATTEMPTS% gtr %TIMEOUT_SECONDS% (
  echo Timeout: %SVC_NAME% did not start within %TIMEOUT_SECONDS% seconds.
  exit /b 1
)

rem Check if port is listening
netstat -ano | findstr ":%SVC_PORT%" | findstr "LISTENING" >nul
if errorlevel 1 (
  echo Attempt %ATTEMPTS%/%TIMEOUT_SECONDS%: %SVC_NAME% not ready yet...
  timeout /t 1 >nul
  goto wait_loop
)

echo %SVC_NAME% is ready after %ATTEMPTS% seconds.
exit /b 0

:kill_port
for /f "tokens=5" %%P in ('netstat -ano ^| findstr ":%~1" ^| findstr "LISTENING"') do taskkill /PID %%P /T /F >nul 2>&1
exit /b 0

:print_status
set "SVC_NAME=%~1"
set "SVC_PORT=%~2"
set "SVC_PID="
for /f "tokens=5" %%P in ('netstat -ano ^| findstr ":%SVC_PORT%" ^| findstr "LISTENING"') do set "SVC_PID=%%P"
if defined SVC_PID (
  echo [UP  ] %SVC_NAME% ^(port %SVC_PORT%^, PID !SVC_PID!^)
) else (
  echo [DOWN] %SVC_NAME% ^(port %SVC_PORT%^)
)
exit /b 0

:start_backend
cd /d "%BACKEND_DIR%"
set "DEBUG=false"
if "%DB_PASSWORD%"=="" (
  echo ERROR: DB password is empty. Update CFG_DB_PASSWORD in manage-servers.bat.
  exit /b 1
)
if "%JWT_SECRET_BASE64%"=="" (
  echo ERROR: JWT secret is empty. Update CFG_JWT_SECRET_BASE64 in manage-servers.bat.
  exit /b 1
)
set "PORT=%PORT_BACKEND%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%

:start_frontend
cd /d "%FRONTEND_DIR%"
set "PORT=%PORT_FRONTEND%"
npm run start
exit /b %ERRORLEVEL%

:start_contassessment
cd /d "%CONTA_DIR%"
set "PORT=%PORT_CONTA%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%

:start_catalog
cd /d "%CATALOG_DIR%"
set "PORT=%PORT_CATALOG%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%

:start_learning
cd /d "%LEARNING_DIR%"
set "PORT=%PORT_LEARNING%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%

:start_assessment
cd /d "%ASSESSMENT_DIR%"
set "PORT=%PORT_ASSESSMENT%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%

:start_audit
cd /d "%AUDIT_DIR%"
set "PORT=%PORT_AUDIT%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%

:start_reporting
cd /d "%REPORTING_DIR%"
set "PORT=%PORT_REPORTING%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%

:start_useraccess
cd /d "%USER_ACCESS_DIR%"
set "PORT=%PORT_USER_ACCESS%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%

:start_search
cd /d "%SEARCH_DIR%"
set "PORT=%PORT_SEARCH%"
mvn -Dmaven.repo.local="%MAVEN_LOCAL_REPO%" -DJWT_SECRET_BASE64="%JWT_SECRET_BASE64%" -DSSO_CLIENT_SECRET="%SSO_CLIENT_SECRET%" -DDB_PASSWORD="%DB_PASSWORD%" spring-boot:run
exit /b %ERRORLEVEL%
