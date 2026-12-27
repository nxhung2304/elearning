## **Status:**
- Review: Approved
- PR: #81 đã merge (2 endpoint) · PR cho lỗi user bị khoá: [#82](https://github.com/nxhung2304/elearning/pull/82) (draft, chưa merge)

## Metadata
- **Title:** API: Course detail + Enroll (mobile Course detail)
- **Phase:** 5 - API (Mobile) · Week 22-23 (Enroll kéo sớm từ mục "API: Enrollments" của Week 24-25)
- **Depends on:** — (#78 đã merge)
- **GitHub Issue:** #80

---

## Description
Thêm 2 endpoint Grape cho màn Course detail của mobile: `GET /api/v1/courses/:id` (thông tin course, section, lesson và người dùng đã đăng ký chưa) và `POST /api/v1/courses/:id/enrollments` (đăng ký course). Cả hai yêu cầu Bearer token. Nguồn: handoff từ repo mobile (`elearning_mobile/specs/issues/course-detail/handoff-backend.md`).

---

## Acceptance Criteria
- [x] `GET /api/v1/courses/:id` chỉ mở được course `published` + chưa discard, cho mọi role; course không tồn tại / chưa publish / đã discard → `404 not_found`.
- [x] Detail trả: `id, title, slug, description, level, price, total_lessons, category { id, name }, teacher { id, name }, enrolled, sections[]`; mỗi section `{ id, title, position, lessons[] }`, mỗi lesson `{ id, title, lesson_type, duration_seconds, is_preview, position }`, không có nội dung bài học.
- [x] Section và lesson sắp theo `position`; ẩn section/lesson đã discard và lesson chưa publish; section không còn lesson nào vẫn trả với `lessons: []`.
- [x] `enrolled` là `true` chỉ khi người dùng có enrollment `active` chưa discard với course đó.
- [x] `POST /api/v1/courses/:id/enrollments`: tạo mới → `201`; đã `active` → `200` với cùng enrollment; đang `revoked`/`expired` → kích hoạt lại chính dòng đó, `201`. Body: `{ data: { id, course_id, status, enrolled_at } }`.
- [x] Enroll course `price` > 0 vẫn được (giống web, chưa có thanh toán); role không có quyền tạo enrollment (teacher) → `403 forbidden`.
- [x] User không active (`inactive`, `suspended`, `deleted`) mà token còn hạn → `401 unauthorized`, body giống sai token, ở mọi endpoint API cần đăng nhập; không tạo enrollment.
- [x] Lỗi dùng format chung `{ "errors": [{ "code", "message" }] }`: thiếu/sai token → `401 unauthorized`; `:id` không phải số → `422 invalid_params`.
- [x] Response mẫu lấy từ lần gọi thật được dán vào mục Samples (đủ các ca handoff yêu cầu, xem Notes).

---

## Implementation Checklist
- [x] `app/services/api/error_codes.rb` — thêm `not_found` (404) và `forbidden` (403).
- [x] `app/entities/` — entity cho course detail, section, lesson, enrollment.
- [x] `app/grape/api/v1/courses.rb` — `GET /:id`: tìm trong `Course.by_published`, không thấy → 404; eager load section/lesson để tránh N+1, lọc và sắp xếp trong entity; tính `enrolled`.
- [x] `app/grape/api/base.rb` — `rescue_from` cho `RecordNotFound`, `AccessDenied`, `RecordInvalid` + helper `authorize!` (đã merge ở PR #81; test 404, 403, 422 nằm trong `enrollments_test.rb`).
- [x] `app/grape/api/v1/enrollments.rb` (nested dưới course) — enroll theo logic `EnrollmentsController#create`, kiểm tra quyền bằng helper `authorize! :create, enrollment`; mount trong `v1/base.rb`.
- [x] `app/entities/course_detail_entity.rb` — tách khỏi `CoursesEntity` (list chỉ giữ field của list; detail thêm `description`, `enrolled`, `sections`); xoá code debug ở `courses.rb` (đã merge ở PR #81).
- [x] `test/integration/api/v1/` — `course_detail_test.rb` và `enrollments_test.rb` phủ các Acceptance Criteria (83 test tích hợp pass, đã merge ở PR #81).
- [x] Chạy API thật, lấy response mẫu, dán vào mục Samples (`RAILS_ENV=test bin/rails api:samples`, đã merge ở PR #81).
- [x] `bin/rubocop` và `bin/rails test` pass (chạy lại trên `main` `d429063`: 372 test pass, RuboCop không có lỗi).

**Sửa lỗi user bị khoá không nhận JSON 401 chuẩn** ([plan](./api-course-detail-and-enroll/implement.md))
- [x] `app/grape/api/base.rb` — `current_user` bắt `throw :warden` của Devise và trả `nil`, để `authenticate!` trả `401 unauthorized`.
- Các test dưới đây so toàn bộ body 401 chuẩn `{ "errors": [{ "code": "unauthorized", "message": "Unauthorized" }] }`, không chỉ so code. Ít nhất một ca gửi header `Accept: application/json`.
- [x] `test/integration/api/v1/course_detail_test.rb` — user `inactive`, `suspended` và `deleted` có token còn hạn → 401.
- [x] `test/integration/api/v1/enrollments_test.rb` — user `inactive`, `suspended` và `deleted` có token còn hạn → 401, không tạo enrollment.
- [x] `test/integration/api/v1/course_categories_test.rb` — một test user bị khoá có token còn hạn → 401.
- [x] `test/integration/api/v1/courses_test.rb` — một test user bị khoá có token còn hạn gọi danh sách course → 401.
- [x] `test/integration/api/v1/auth_test.rb` — một test user bị khoá có token còn hạn gọi sign-out → 401.
- [x] `bin/rubocop` và `bin/rails test` pass sau khi sửa (381 test pass trên database test tạm; RuboCop không lỗi ở các file đã sửa).

---

## Flow
```
POST /api/v1/courses/:id/enrollments
    → authenticate! (401: thiếu/sai token, hoặc user không active)
    → Course.by_published.find_by(id) (404)
    → find_or_initialize enrollment(user, course)
        ├── đã active → 200, không đổi gì
        └── mới / revoked / expired → activate
    → authorize! :create (403: teacher)
    → save → 201 / 422 validation_failed
```

---

## Out of Scope
- Huỷ đăng ký, thanh toán cho course có phí.
- Nội dung bài học, video, file đính kèm (task Lesson player / Lesson resources).
- Tìm course theo `slug`.

---

## Key Decisions
- **Tìm theo `id`, không theo `slug`** — mobile đã có `id` từ list. FriendlyId `finders` cho `find` nhận cả slug, nên khai báo `:id` là Integer để giữ một contract duy nhất.
- **Detail không dùng `Ability`** — giống #78: ability của teacher chặn đọc course của teacher khác, nhưng detail chỉ là thông tin catalog. Enroll thì có dùng `Ability` vì là thao tác ghi.
- **`enrolled` chỉ tính `active`** — khớp `Course#enrollment_for` và rule đọc lesson trong `Ability`.
- **Course có phí vẫn enroll được** — giữ giống web cho tới khi có Payment; phải chặn lại khi làm Payment.
- **Xử lý lỗi tập trung trong `Api::Base`** — `rescue_from :all` từng biến mọi exception (kể cả `RecordNotFound`) thành 500. Đã thêm handler cho `ActiveRecord::RecordNotFound` (404 `not_found`), `CanCan::AccessDenied` (403 `forbidden`), `ActiveRecord::RecordInvalid` (422 `validation_failed`) và helper `authorize!`; endpoint dùng `find_by!`, `authorize!`, `save!` thay cho `error!` từng chỗ.
- **User không active → 401, không phải 403** — Devise chặn user ngay ở bước xác thực, trước khi tới `Ability`. Áp dụng cho mọi endpoint API cần đăng nhập. Teacher enroll vẫn là 403.

---

## Notes
- Đã sửa ở `current_user` trong `app/grape/api/base.rb`; mô tả dưới đây là hành vi trước khi sửa.
- PR #81 còn thiếu một ca: user bị admin khoá khi token còn hạn (1 ngày, `config/initializers/devise.rb`) không nhận body lỗi chuẩn của API. Không có enrollment nào được tạo.
  - Request không có header `Accept: application/json`: nhận 302 tới `/auth/sign_in`.
  - Request có header đó (app mobile đang gửi, `elearning_mobile/lib/core/network/api_client.dart:42`): nhận 401 nhưng body là `{ "error": "..." }` của Devise.
- `total_lessons` là cột teacher tự nhập, không đếm từ lesson, nên có thể khác số lesson trả về.
- Enrollment `completed` cho ra `enrolled: false`, và enroll lại sẽ đưa nó về `active` (web cũng vậy). Cần xác nhận lại khi làm Course progress.
- Samples cần có: detail có nhiều section (có lesson preview, lesson không preview, lesson không có `duration_seconds`) lúc chưa enroll và lúc đã enroll; course không có section; enroll mới; enroll khi đã enroll; 401; 404.
- Mục story liên quan: "API: Courses, Sections, Lessons" và một phần "API: Enrollments"; `story.md` chưa đổi.

---

## Samples

Lấy từ request thật qua Rack (toàn bộ middleware, Devise, JWT) bằng lệnh `RAILS_ENV=test bin/rails api:samples`; chạy lại được nhiều lần, dữ liệu rollback sau mỗi lần. Id và nội dung ngẫu nhiên thay đổi theo mỗi lần chạy.

#### Course detail, not enrolled

`GET /api/v1/courses/30` -> 200

```json
{
  "id": 30,
  "title": "Debitis et voluptatem.",
  "slug": "debitis-et-voluptatem",
  "level": "beginner",
  "price": "49.5",
  "total_lessons": 27,
  "category": {
    "id": 30,
    "name": "Garden, Outdoors & Baby"
  },
  "teacher": {
    "id": 69,
    "name": "Donella Volkman"
  },
  "description": "Officiis quasi non. Adipisci voluptatem mollitia. Perferendis rerum ad.",
  "enrolled": false,
  "sections": [
    {
      "id": 18,
      "title": "Introduction",
      "position": 1,
      "lessons": [
        {
          "id": 40,
          "title": "Welcome",
          "lesson_type": "video",
          "duration_seconds": 120,
          "is_preview": true,
          "position": 1
        },
        {
          "id": 41,
          "title": "Setup guide",
          "lesson_type": "text",
          "duration_seconds": null,
          "is_preview": false,
          "position": 2
        }
      ]
    },
    {
      "id": 19,
      "title": "Empty section",
      "position": 2,
      "lessons": []
    }
  ]
}
```

#### Course without sections

`GET /api/v1/courses/31` -> 200

```json
{
  "id": 31,
  "title": "Doloremque ut sed.",
  "slug": "doloremque-ut-sed",
  "level": "beginner",
  "price": "76.06",
  "total_lessons": 49,
  "category": {
    "id": 31,
    "name": "Health"
  },
  "teacher": {
    "id": 70,
    "name": "Adrien Durgan"
  },
  "description": "Et eos repudiandae. Et est quia. Sed aut incidunt.",
  "enrolled": false,
  "sections": []
}
```

#### Enroll, new

`POST /api/v1/courses/30/enrollments` -> 201

```json
{
  "data": {
    "id": 10,
    "course_id": 30,
    "status": "active",
    "enrolled_at": "2026-12-27T07:11:51.070Z"
  }
}
```

#### Course detail, enrolled

`GET /api/v1/courses/30` -> 200

```json
{
  "id": 30,
  "title": "Debitis et voluptatem.",
  "slug": "debitis-et-voluptatem",
  "level": "beginner",
  "price": "49.5",
  "total_lessons": 27,
  "category": {
    "id": 30,
    "name": "Garden, Outdoors & Baby"
  },
  "teacher": {
    "id": 69,
    "name": "Donella Volkman"
  },
  "description": "Officiis quasi non. Adipisci voluptatem mollitia. Perferendis rerum ad.",
  "enrolled": true,
  "sections": [
    {
      "id": 18,
      "title": "Introduction",
      "position": 1,
      "lessons": [
        {
          "id": 40,
          "title": "Welcome",
          "lesson_type": "video",
          "duration_seconds": 120,
          "is_preview": true,
          "position": 1
        },
        {
          "id": 41,
          "title": "Setup guide",
          "lesson_type": "text",
          "duration_seconds": null,
          "is_preview": false,
          "position": 2
        }
      ]
    },
    {
      "id": 19,
      "title": "Empty section",
      "position": 2,
      "lessons": []
    }
  ]
}
```

#### Enroll, already enrolled

`POST /api/v1/courses/30/enrollments` -> 200

```json
{
  "data": {
    "id": 10,
    "course_id": 30,
    "status": "active",
    "enrolled_at": "2026-12-27T07:11:51.070Z"
  }
}
```

#### Enroll, teacher (forbidden)

`POST /api/v1/courses/30/enrollments` -> 403

```json
{
  "errors": [
    {
      "code": "forbidden",
      "message": "Forbidden"
    }
  ]
}
```

#### Missing token

`GET /api/v1/courses/30` -> 401

```json
{
  "errors": [
    {
      "code": "unauthorized",
      "message": "Unauthorized"
    }
  ]
}
```

#### Course not found

`GET /api/v1/courses/0` -> 404

```json
{
  "errors": [
    {
      "code": "not_found",
      "message": "Course not found"
    }
  ]
}
```

#### Course not published

`GET /api/v1/courses/32` -> 404

```json
{
  "errors": [
    {
      "code": "not_found",
      "message": "Course not found"
    }
  ]
}
```

#### Id is not a number

`GET /api/v1/courses/abc` -> 422

```json
{
  "errors": [
    {
      "code": "invalid_params",
      "message": "id is invalid"
    }
  ]
}
```
