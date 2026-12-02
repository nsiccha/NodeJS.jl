@echo off
"%NODEJS_NODE_EXECUTABLE%" "%NODEJS_NPM_CLI%" %*
@exit /b %errorlevel%
