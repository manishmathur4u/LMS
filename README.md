# LMS Quiz Application (Spring Boot + Next.js + PostgreSQL)

## What is implemented
- Spring Boot REST backend with Hibernate (JPA), PostgreSQL
- Next.js frontend with:
  - Login page (direct credentials + SSO initiation)
  - Quiz page with category/exam selection and 30 random questions
  - Admin panel for category, exam, and question management
  - Global + exam-level cooling period configuration
  - Category-based question filtering in admin panel
  - Audit log viewer for compliance tracking
- Authentication and authorization:
  - JWT login via iConnect Sign-in API (`https://iconnect-e1.ensylon.com/api/auth/signin`)
  - `/api/v1/auth/login` accepts Base64-encoded `username` and `password`; backend forwards Base64 values to iConnect using `POST`
  - OAuth2 SSO integration hooks for `https://iconnect.ensylon.com/`
  - RBAC roles: `FTE`, `HR_ADMIN`, `MANAGER`, `ADMIN`
  - Admin APIs restricted to `ADMIN` role
- Audit logging:
  - login success/failure
  - encoded login credential audit trail for iConnect API authentication
  - exam access/start
  - cooling-period blocked retake attempts
  - exam completion, result, score
- Excel-driven question import from `security_awareness_quiz_100_questions.xlsx` (`LMS Security Quiz` sheet)
- Default seeded exam model:
  - Category: `Quality Assurance and Compliance`
  - Exam: `SAQ Assessment`

## Folder structure
- `backend` - Java Spring Boot API
- `frontend` - Next.js UI
- `database/lms_schema.sql` - PostgreSQL bootstrap notes
- `security_awareness_quiz_100_questions.xlsx` - Excel source file

## Database design
Master tables:
- `exam_category_master`
- `quiz_master`
- `question_master`
- `question_option_master`
- `app_user`
- `user_role_map`
- `app_setting_master`
- `auth_credential_audit_txn`

Transaction tables:
- `quiz_session_txn`
- `session_question_txn`
- `session_answer_txn`
- `audit_log_txn`

All primary keys, foreign keys, unique constraints, and option checks are included.

## Backend setup
1. Create PostgreSQL DB and schema:
   - Option A: Let backend auto-create DB and schema on startup (recommended).
   - Option B: Execute `database/lms_schema.sql` manually.
2. Configure DB variables:
   - `DB_URL` (example: `jdbc:postgresql://localhost:5432/lms_quiz_db`)
   - `DB_USER` (default: `postgres`)
   - `DB_PASSWORD` (default: `Jaipur@01`)
3. Configure security/SSO (optional env overrides):
   - `JWT_SECRET_BASE64`
   - `JWT_EXPIRATION_SECONDS`
   - `SSO_LOGIN_URL`
   - `SSO_AUTHORIZATION_URL`
   - `SSO_CLIENT_ID`
   - `SSO_CLIENT_SECRET`
   - `SSO_AUTH_URI`
   - `SSO_TOKEN_URI`
   - `SSO_USERINFO_URI`
   - `SSO_JWKS_URI`
   - `POST_LOGIN_REDIRECT` (default: `http://localhost:3000/auth/callback`)
4. (Optional) Excel config:
   - `EXCEL_FILE_PATH` (default: `../security_awareness_quiz_100_questions.xlsx`)
   - `EXCEL_SHEET_NAME` (default: `LMS Security Quiz`)
5. Run backend:
   ```bash
   cd backend
   mvn spring-boot:run
   ```

Swagger UI:
- `http://localhost:8080/swagger-ui.html`

## Frontend setup
1. Ensure Node.js (18+) and npm are installed.
2. Run:
   ```bash
   cd frontend
   npm install
   npm run dev
   ```
3. Open:
   - `http://localhost:3000`

Environment variable (optional):
- `NEXT_PUBLIC_API_BASE_URL=http://localhost:8080/api/v1`

## Default local users
- `admin / Admin@123` (ADMIN)
- `developer / Developer@123` (FTE)
- `operations / Operations@123` (HR_ADMIN)
- `manager / Manager@123` (MANAGER)

## API summary
Auth APIs:
- `POST /api/v1/auth/login`
- `GET /api/v1/auth/sso-url`

Catalog APIs:
- `GET /api/v1/catalog/categories`
- `GET /api/v1/catalog/exams?categoryId=`

Quiz APIs:
- `POST /api/v1/quiz/sessions/start`
- `POST /api/v1/quiz/sessions/{sessionId}/answers`
- `POST /api/v1/quiz/sessions/{sessionId}/complete`
- `GET /api/v1/quiz/sessions/{sessionId}`

Admin APIs:
- `GET /api/v1/admin/categories`
- `POST /api/v1/admin/categories`
- `PUT /api/v1/admin/categories/{categoryId}`
- `DELETE /api/v1/admin/categories/{categoryId}`
- `GET /api/v1/admin/exams?categoryId=`
- `POST /api/v1/admin/exams`
- `PUT /api/v1/admin/exams/{examId}`
- `DELETE /api/v1/admin/exams/{examId}`
- `GET /api/v1/admin/settings/cooling-period`
- `PUT /api/v1/admin/settings/cooling-period`
- `GET /api/v1/admin/questions`
- `GET /api/v1/admin/questions/{questionId}`
- `POST /api/v1/admin/questions`
- `PUT /api/v1/admin/questions/{questionId}`
- `DELETE /api/v1/admin/questions/{questionId}`
- `GET /api/v1/admin/audit-logs`

## Microservice Migration (Phase 1)
- Added decomposition audit: `docs/microservice-decomposition-audit.md`
- Rebranded AI module to **AI ContAssessment**
- New admin API base path: ` /api/v1/admin/ai-contassessment `
- Added standalone service scaffold: `services/ai-contassessment-service`
  - `POST /api/v1/contassessment/preview`
  - `POST /api/v1/contassessment/generate`
  - `GET /api/v1/contassessment/generate/status/{jobId}`
  - `GET /api/v1/contassessment/prompts`

- Additional microservice scaffolds created under `services/`:
  - `catalog-service`
  - `learning-service`
  - `assessment-service`
  - `user-access-service`
  - `audit-service`
  - `reporting-service`
- Service contracts reference: `docs/service-contracts.md`
