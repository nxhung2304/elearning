Tổng: 7 MUST / 2 SHOULD / 2 NIT · 1 Assumption · 1 Pending confirmation · 2 Spec to review · 2 Out of scope
Theo nguồn (số finding có nguồn đó tham gia): review-branch 9 · code-review 7 · spec-review 5 (chưa tính các mục Pending / Spec to review)

Ghi chú nguồn: cả 3 nguồn chạy được. Review-branch và code-review chạy trong môi trường không cài được gem nên không chạy được `bin/rails test` và `bin/rubocop`; em cũng không chạy lại được (Bundler::GemNotFound). Kết quả "344 test pass, rubocop không lỗi" trong spec là của lần chạy trước, chưa kiểm lại ở đây.
Review-branch và code-review chạy có thể thấy spec (đã stage thay đổi nên không dùng worktree).
48 file chỉ đổi header annotate (`# Database name: primary`) trong app/models, test/factories, test/models: giữ trong nhánh theo ý anh; cả 2 nguồn xác nhận chỉ là comment, không làm hỏng gì.

---

### 1. [MUST] — Bỏ `created_at`/`updated_at` khỏi BaseEntity làm đổi response của Auth API
- **Nguồn:** `review-branch`, `code-review`, `spec-review`
- **Phân loại:** In scope · Verified · Diff chạm: có · Liên quan mục tiêu issue: không (spec không yêu cầu)
- **File:** app/entities/base_entity.rb:6-11 (dòng bị xóa); app/entities/user_entity.rb; app/entities/auth_entity.rb:8-9
- **Vấn đề:** `UserEntity` kế thừa `BaseEntity`, nên object `user` trong sign-up/sign-in/refresh (auth.rb:14) mất `created_at`/`updated_at`. Không test nào kiểm timestamp nên không ai phát hiện. Hai dòng `unexpose :updated_at/:created_at` ở AuthEntity giờ không làm gì.
- **Fix:** Khuyến nghị: khôi phục `base_entity.rb` như cũ, và thêm `unexpose :created_at, :updated_at` vào `CoursesEntity` và `CourseCategoriesEntity` (cùng cách AuthEntity đang làm, spec không cho course item có timestamp). Cách khác: giữ BaseEntity mới và chuyển 2 `expose` timestamp vào `UserEntity` (phải dọn thêm 2 dòng `unexpose` thừa ở AuthEntity). Cách 1 ít đụng code cũ hơn. Sketch, not compiled: `unexpose :created_at, :updated_at` đặt trong 2 entity mới.

### 2. [MUST] — `present_paginated` ở `Api::Base` gọi `pagy` nhưng `Pagy::Backend` chỉ include trong từng endpoint
- **Nguồn:** `review-branch`, `code-review`
- **Phân loại:** In scope · Verified · Diff chạm: có · Liên quan: có
- **File:** app/grape/api/base.rb:29-34; app/grape/api/v1/courses.rb:7; app/grape/api/v1/course_categories.rb:6-8
- **Vấn đề:** Endpoint mới nào gọi `present_paginated` mà quên `include Pagy::Backend` sẽ dính NoMethodError, bị `rescue_from :all` biến thành 500. Đồng thời `course_categories.rb` include `Pagy::Backend` nhưng không phân trang (include thừa).
- **Fix:** Đặt `include Pagy::Backend` trong `helpers` của `Api::Base`, xóa include ở `courses.rb` và `course_categories.rb`. Giữ nguyên cách `present_paginated` đã có. Ghi chú trong spec ("Pagy Backend phải include trong helpers của Grape") vẫn đúng.

### 3. [MUST] — `q[level_eq]` kiểm tra bằng `0..2` cứng, trong khi spec ghi `Course.levels.values`
- **Nguồn:** `review-branch`, `code-review`
- **Phân loại:** In scope · Verified (có dòng spec Implementation Checklist: "`level_eq` thuộc `Course.levels.values`") · Diff chạm: có · Liên quan: có
- **File:** app/grape/api/v1/courses.rb:24
- **Vấn đề:** Thêm một level vào enum thì API vẫn trả 422 cho giá trị mới cho đến khi sửa tay dải `0..2`.
- **Fix:** `optional :level_eq, type: Integer, values: Course.levels.values`. Test "rejects invalid params" dùng giá trị 9 nên vẫn đúng.

### 4. [MUST] — Thân endpoint `GET /courses` rối: if/else lồng, `and return` thừa, gọi `declared(params)` nhiều lần
- **Nguồn:** `review-branch`, `code-review`
- **Phân loại:** In scope · Verified · Diff chạm: có · Liên quan: có
- **File:** app/grape/api/v1/courses.rb:9-11, 33-50
- **Vấn đề:** `course_filter_params` dựng lại `declared(params)` mỗi lần gọi (tối đa 4 lần/request); `.present?` thừa; `and return` ở dòng 38 không cần vì nhánh đã kết thúc; có dòng trống thừa trước `else`.
- **Fix:** Gán `filters = (declared(params)[:q] || {}).to_h` một lần, dùng guard clause cho trường hợp category không tồn tại (`Course.none`), còn lại gọi `present_published_courses` một lần. Giữ nguyên hành vi hiện có (đã có test). Sketch, not compiled:
  `category_id = filters.delete("category_id_eq")` rồi nếu `category_id` có: tìm category kept, không thấy thì `present_paginated(Course.none, ...)`, thấy thì `filters[:category_id_in] = subtree_ids`. Kiểm lại: `filters` phải có key chuỗi (test "filters by category including its subtree" kiểm đúng điểm này).

### 5. [MUST] — `require "pagy/extras/metadata"` không được dùng
- **Nguồn:** `review-branch`, `code-review`, `spec-review`
- **Phân loại:** In scope · Verified · Diff chạm: có · Liên quan: không (spec chỉ nhắc extra `overflow`)
- **File:** config/initializers/pagy.rb:4
- **Vấn đề:** `meta` được dựng tay trong `present_paginated`; không nơi nào gọi `pagy_metadata`. Nạp thừa module khi boot.
- **Fix:** Xóa dòng `require "pagy/extras/metadata"`, giữ `overflow`.

### 6. [MUST] — `db/cache_schema.rb` bị dump lại, không thuộc issue và không phải annotate
- **Nguồn:** `review-branch`, `spec-review`
- **Phân loại:** In scope (nằm trong diff) · Verified · Diff chạm: có · Liên quan mục tiêu: không
- **File:** db/cache_schema.rb:1-25
- **Vấn đề:** Header đổi Rails 7.2 sang 8.1, bỏ `limit:`, thêm `enable_extension`. Review-branch đánh giá trên Postgres kết quả tương đương (không vỡ), nhưng lẫn vào PR của API courses.
- **Fix:** Bỏ khỏi nhánh này: `git restore --staged --worktree db/cache_schema.rb`, hoặc để vào commit `chore` riêng.

### 7. [MUST] — Ghi chú spec nói 2 endpoint đều có test token sai, nhưng `course_categories` chỉ có test thiếu token
- **Nguồn:** `spec-review`
- **Phân loại:** In scope · Verified (spec Notes: "2 endpoint có test thiếu token và token sai"; test/integration/api/v1/course_categories_test.rb:24-29 chỉ có "requires a token") · Diff chạm: có · Liên quan: có
- **File:** test/integration/api/v1/course_categories_test.rb:24-29; so với courses_test.rb:43-48
- **Vấn đề:** Spec và test lệch nhau; thiếu test token sai cho course_categories.
- **Fix:** Thêm test "rejects an invalid token" cho course_categories, copy cách viết ở courses_test.rb:43-48 (không cần sửa lại spec).

### 8. [SHOULD · Assumption] — Hai dòng trống liên tiếp trước `present_paginated`
- **Nguồn:** `review-branch`, `code-review`
- **Phân loại:** In scope · Assumption (cả 2 nguồn chưa chạy được RuboCop) · Diff chạm: có · Liên quan: có
- **File:** app/grape/api/base.rb:27-28 (em xác nhận có 2 dòng trống trong diff)
- **Vấn đề:** Nếu rubocop-rails-omakase bật `Layout/EmptyLines`, hook Overcommit chặn commit. Spec nói rubocop pass, nên có thể omakase không bắt lỗi này.
- **Fix:** Chạy `bin/rubocop app/grape/api/base.rb` trước. Nếu không bị bắt, có thể bỏ qua; nếu bị bắt, xóa một dòng trống.

### 9. [SHOULD] — Generator `gen-api` bị sửa ngoài yêu cầu spec, và `--actions` không kiểm tra tên action
- **Nguồn:** `spec-review`, `code-review`
- **Phân loại:** In scope · Verified (spec không nhắc generator; code-review nêu kịch bản `ACTIONS="list detail"`) · Diff chạm: có · Liên quan: không
- **File:** lib/generators/grape_api/grape_api_generator.rb:6-32; lib/generators/grape_api/templates/api.rb.tt; Makefile:21,59-60
- **Vấn đề:** Thêm `--actions`, đổi `API` thành `Api`, class sinh ra kế thừa `Api::Base`. Tên action sai bị bỏ qua im lặng: `make gen-api NAME=posts ACTIONS="list detail"` vẫn thành công và sinh `resource :posts do end` rỗng, vẫn được mount ở v1/base.rb. (Review-branch kiểm `Api::` khớp `mount Api::V1::Health` và thấy ổn.)
- **Fix:** Khuyến nghị tách phần generator sang commit riêng (không thuộc issue #78). Nếu giữ: `raise Thor::Error` khi action không nằm trong `ACTIONS`. Chưa có test cho generator.

### 10. [NIT] — Tên entity số nhiều, entity cũ số ít
- **Nguồn:** `review-branch`
- **Phân loại:** In scope · Verified · Diff chạm: có · Liên quan: có
- **File:** app/entities/courses_entity.rb, app/entities/course_categories_entity.rb
- **Vấn đề:** `CoursesEntity`/`CourseCategoriesEntity` trong khi `UserEntity`, `AuthEntity` số ít, mỗi entity đại diện 1 record.
- **Fix:** Đổi thành `CourseEntity`, `CourseCategoryEntity` (cập nhật chỗ `with:` ở 2 endpoint). Có thể bỏ qua nếu anh muốn giữ tên theo cách sinh của generator.

### 11. [NIT] — `Course.delete_all` trong `setup` không cần
- **Nguồn:** `review-branch`
- **Phân loại:** In scope · Verified (không có fixture course; mỗi test chạy trong transaction riêng) · Diff chạm: có · Liên quan: có
- **File:** test/integration/api/v1/courses_test.rb:9
- **Vấn đề:** Dòng thừa.
- **Fix:** Xóa dòng đó (không làm yếu assertion nào).

---

## Cần xác nhận (Pending confirmation)

### P1. [ĐÃ CHỐT] Hành vi với category đã discard khi lọc theo `q[category_id_eq]`
- **Kết quả:** anh chốt: course dưới category con đã discard không hiện; category cha đã discard trả `[]`. Code hiện tại đã đúng, vì model `CourseCategory` chặn discard khi nhánh còn course kept (`before_discard :ensure_subtree_has_no_active_courses`, course_category.rb:30,65) và cascade discard xuống con (`after_discard`). Đã thêm 2 test (courses_test.rb, "excludes courses under a discarded subcategory..." và "returns an empty list with meta for a discarded category"); chạy `bin/rails test test/integration/api/v1`: 55 runs, 0 failures. Chưa commit.
- **Nguồn:** `spec-review`
- **File:** app/grape/api/v1/courses.rb:35, 40; test/integration/api/v1/courses_test.rb:158-173
- **Vấn đề:** (a) Category cha bị discard hiện được coi như không tồn tại, trả `data: []`; spec chỉ định nghĩa trường hợp "không tồn tại". (b) `subtree.kept` chỉ bỏ chính category bị discard; category còn kept nằm dưới một category con đã discard vẫn bị tính vào subtree. (c) Test "discarded child" dùng một category anh em không có course nên không kiểm được các trường hợp trên. Review-branch cho rằng discard đã được test; em kiểm lại thì test chỉ gồm danh sách categories và category không tồn tại, không có trường hợp lọc theo category đã discard.
- **Câu hỏi (anh/spec owner):** Course thuộc subtree dưới một category con đã discard có hiện khi lọc theo category cha không? Category cha đã discard trả `[]` có đúng ý không?
- **Nếu trả lời "không/khác":** đổi logic subtree (ví dụ loại cả nhánh dưới category discard) và thêm test với course thật trong nhánh đó.

## Spec cần xem lại (Spec to review)

### S1. Test token hết hạn
- **Nguồn:** `spec-review`
- **File:** không có trong diff
- **Trích spec:** Acceptance Criteria: "thiếu/hết hạn token → `401 unauthorized`"; Notes: "Token hết hạn: không viết test riêng... cơ chế xác thực dùng chung đã có test (`auth_test.rb`...)", Samples: "Chưa có: mẫu 401 token hết hạn".
- **Câu hỏi:** Spec đã chọn dựa vào test dùng chung thay vì test riêng cho 2 endpoint; lựa chọn này còn đúng không, và có chấp nhận thiếu mẫu 401 hết hạn?

### S2. [ĐÃ CHỐT] Extra `overflow` bật toàn app
- **Kết quả:** anh chấp nhận web cũng trả trang rỗng khi `page` vượt trang cuối. Không đổi code.
- **Nguồn:** `code-review` (review-branch cũng ghi nhận)
- **File:** config/initializers/pagy.rb:5
- **Trích spec:** Notes: "đã bật extra `overflow` trong `config/initializers/pagy.rb` (mặc định `:empty_page`...)".
- **Câu hỏi:** Spec chọn bật overflow để API trả `[]`; nhưng cấu hình là global nên các trang web (ví dụ `/courses?page=999`) cũng không còn raise `Pagy::OverflowError` mà hiện trang rỗng. Chấp nhận thay đổi này cho web không? Nếu không, cần giới hạn riêng cho API.

## Ngoài phạm vi / không cần đổi

- app/models/course.rb:62-63 (scope `by_published`, `ordered_by_published_at`) — `spec-review`: spec-review ghi là phần thêm vào giao diện model, nhưng đây chính là cách hiện thực AC1 ("chỉ trả course published + chưa discard, sắp theo published_at"). Classification: In scope, không đổi.
- 48 file header annotate (app/models, test/factories, test/models) — `review-branch`, `code-review`: chỉ là comment, anh chủ động muốn giữ; không hỏng gì.
