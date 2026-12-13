## **Status:**
- Review: Approved
- PR: Todo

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
- [ ] `GET /api/v1/courses/:id` chỉ mở được course `published` + chưa discard, cho mọi role; course không tồn tại / chưa publish / đã discard → `404 not_found`.
- [ ] Detail trả: `id, title, slug, description, level, price, total_lessons, category { id, name }, teacher { id, name }, enrolled, sections[]`; mỗi section `{ id, title, position, lessons[] }`, mỗi lesson `{ id, title, lesson_type, duration_seconds, is_preview, position }`, không có nội dung bài học.
- [ ] Section và lesson sắp theo `position`; ẩn section/lesson đã discard và lesson chưa publish; section không còn lesson nào vẫn trả với `lessons: []`.
- [ ] `enrolled` là `true` chỉ khi người dùng có enrollment `active` chưa discard với course đó.
- [ ] `POST /api/v1/courses/:id/enrollments`: tạo mới → `201`; đã `active` → `200` với cùng enrollment; đang `revoked`/`expired` → kích hoạt lại chính dòng đó, `201`. Body: `{ data: { id, course_id, status, enrolled_at } }`.
- [ ] Enroll course `price` > 0 vẫn được (giống web, chưa có thanh toán); role không có quyền tạo enrollment (teacher, user không active) → `403 forbidden`.
- [ ] Lỗi dùng format chung `{ "errors": [{ "code", "message" }] }`: thiếu/sai token → `401 unauthorized`; `:id` không phải số → `422 invalid_params`.
- [ ] Response mẫu lấy từ lần gọi thật được dán vào mục Samples (đủ các ca handoff yêu cầu, xem Notes).

---

## Implementation Checklist
- [ ] `app/services/api/error_codes.rb` — thêm `not_found` (404) và `forbidden` (403).
- [ ] `app/entities/` — entity cho course detail, section, lesson, enrollment.
- [ ] `app/grape/api/v1/courses.rb` — `GET /:id`: tìm trong `Course.by_published`, không thấy → 404; eager load section/lesson đã lọc để tránh N+1; tính `enrolled`.
- [ ] `app/grape/api/v1/enrollments.rb` (nested dưới course) — enroll theo logic `EnrollmentsController#create`, kiểm tra quyền bằng `Ability.new(current_user).can?(:create, enrollment)`; mount trong `v1/base.rb`.
- [ ] `test/integration/api/v1/` — request test cho mọi Acceptance Criteria.
- [ ] Chạy API thật, lấy response mẫu, dán vào mục Samples.
- [ ] `bin/rubocop` và `bin/rails test` pass.

---

## Flow
```
POST /api/v1/courses/:id/enrollments
    → authenticate! (401)
    → Course.by_published.find_by(id) (404)
    → find_or_initialize enrollment(user, course)
        ├── đã active → 200, không đổi gì
        └── mới / revoked / expired → activate
    → Ability can?(:create) (403)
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
- **Cần xử lý 404 tường minh** — `rescue_from :all` trong `Api::Base` đang biến mọi exception (kể cả `RecordNotFound`) thành 500.

---

## Notes
- `total_lessons` là cột teacher tự nhập, không đếm từ lesson, nên có thể khác số lesson trả về.
- Enrollment `completed` cho ra `enrolled: false`, và enroll lại sẽ đưa nó về `active` (web cũng vậy). Cần xác nhận lại khi làm Course progress.
- Samples cần có: detail có nhiều section (có lesson preview, lesson không preview, lesson không có `duration_seconds`) lúc chưa enroll và lúc đã enroll; course không có section; enroll mới; enroll khi đã enroll; 401; 404.
- Mục story liên quan: "API: Courses, Sections, Lessons" và một phần "API: Enrollments"; `story.md` chưa đổi.
