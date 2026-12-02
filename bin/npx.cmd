@echo off
"%NODEJS_NODE_EXECUTABLE%" "%NODEJS_NPX_CLI%" %*
@exit /b %errorlevel%
