# Environment Setup Script for LMS-Ensylon
# Run this script to generate secure defaults and set up your environment

Write-Host "LMS-Ensylon Environment Setup" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Green

# Generate secure JWT secret
Write-Host "`nGenerating secure JWT secret..." -ForegroundColor Yellow
try {
    $jwtSecret = openssl rand -base64 32 2>$null
    if (-not $jwtSecret) {
        # Fallback if openssl is not available
        $randomBytes = New-Object byte[] 32
        $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
        $rng.GetBytes($randomBytes)
        $jwtSecret = [Convert]::ToBase64String($randomBytes)
    }
    Write-Host "✓ JWT Secret generated successfully" -ForegroundColor Green
} catch {
    Write-Host "⚠ Could not generate JWT secret automatically" -ForegroundColor Red
    $jwtSecret = "your-generated-base64-secret-here"
}

# Create .env file
$envContent = @"
# LMS-Ensylon Environment Configuration
# Generated on: $(Get-Date)

# ===========================================
# CRITICAL SECURITY VARIABLES (REQUIRED)
# ===========================================

# JWT Secret - Base64 encoded, minimum 256 bits
JWT_SECRET_BASE64=$jwtSecret

# Database Configuration
DB_URL=jdbc:postgresql://localhost:5432/lms_quiz_db
DB_USER=postgres
DB_PASSWORD=change-this-database-password

# SSO Configuration  
SSO_CLIENT_ID=lms-app
SSO_CLIENT_SECRET=change-this-sso-client-secret

# ===========================================
# OPTIONAL CONFIGURATION VARIABLES
# ===========================================

# CORS Configuration
CORS_ALLOWED_ORIGINS=http://localhost:3000

# JWT Cookie Settings
JWT_COOKIE_NAME=lms_access_token
JWT_COOKIE_SECURE=false  # Set to true in production (HTTPS)
JWT_EXPIRATION_SECONDS=28800  # 8 hours

# SSO URLs (defaults to Ensylon iConnect)
SSO_AUTH_URI=https://iconnect.ensylon.com/oauth2/authorize
SSO_TOKEN_URI=https://iconnect.ensylon.com/oauth2/token
SSO_USERINFO_URI=https://iconnect.ensylon.com/userinfo
SSO_USER_NAME_ATTR=preferred_username
SSO_JWKS_URI=https://iconnect.ensylon.com/oauth2/jwks

# Application URLs
SSO_LOGIN_URL=https://iconnect.ensylon.com/
SSO_AUTHORIZATION_URL=/oauth2/authorization/iconnect
ICONNECT_SIGNIN_URL=https://iconnect-e1.ensylon.com/api/auth/signin
ICONNECT_TIMEOUT_SECONDS=15
POST_LOGIN_REDIRECT=http://localhost:3000/auth/callback

# Database Settings
JPA_DDL_AUTO=update  # Use 'update' for development, 'none' for production
DB_AUTO_CREATE_ENABLED=true

# API Configuration
NEXT_PUBLIC_API_BASE_URL=http://localhost:8080/api/v1

# Logging
LOGGING_LEVEL_ROOT=INFO
LOGGING_LEVEL_SPRING=INFO
LOGGING_LEVEL_HIBERNATE=INFO
"@

$envFile = ".env"
$envContent | Out-File -FilePath $envFile -Encoding UTF8
Write-Host "✓ Environment file created: $envFile" -ForegroundColor Green

Write-Host "`n🔐 SECURITY SETUP REQUIRED:" -ForegroundColor Red
Write-Host "Please update the following values in $envFile:" -ForegroundColor Yellow
Write-Host "1. DB_PASSWORD - Set your actual database password" -ForegroundColor White
Write-Host "2. SSO_CLIENT_SECRET - Set your actual SSO client secret" -ForegroundColor White
Write-Host "3. Review and update other configuration values as needed" -ForegroundColor White

Write-Host "`n📋 Next Steps:" -ForegroundColor Cyan
Write-Host "1. Update the required values in $envFile" -ForegroundColor White
Write-Host "2. Set environment variables: `$env:JWT_SECRET_BASE64 = 'your-secret'`" -ForegroundColor White
Write-Host "3. Or use a .env file loader in your application" -ForegroundColor White
Write-Host "4. Test application startup to validate configuration" -ForegroundColor White

Write-Host "`n✅ Setup complete!" -ForegroundColor Green
