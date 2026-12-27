require "test_helper"

class Api::V1::EnrollmentsTest < ActionDispatch::IntegrationTest
  setup do
    @student = create(:user, :student)
    @course = create(:course, :published)
  end

  def enroll(course_id, user: @student)
    headers = user ? { "Authorization" => "Bearer #{issue_access_token(user)}" } : {}
    post "/api/v1/courses/#{course_id}/enrollments", headers: headers
  end

  def issue_access_token(user)
    access_token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    access_token
  end

  def json
    JSON.parse(response.body)
  end

  def with_invalid_enrollment
    original_method = Enrollment.instance_method(:valid?)
    Enrollment.define_method(:valid?) do |*|
      errors.add(:base, "forced invalid")
      false
    end
    yield
  ensure
    Enrollment.define_method(:valid?, original_method)
  end

  def error_code
    json["errors"].first["code"]
  end

  test "requires a token" do
    enroll(@course.id, user: nil)

    assert_response :unauthorized
    assert_equal "unauthorized", error_code
  end

  %i[inactive suspended deleted].each do |status|
    test "does not enroll a user who is #{status} and still has a valid token" do
      access_token = issue_access_token(@student)
      @student.update!(status: status)

      assert_no_difference -> { Enrollment.count } do
        post "/api/v1/courses/#{@course.id}/enrollments",
             headers: { "Authorization" => "Bearer #{access_token}", "Accept" => "application/json" }
      end

      assert_response :unauthorized
      assert_equal({ "errors" => [ { "code" => "unauthorized", "message" => "Unauthorized" } ] }, json)
    end
  end

  test "creates an active enrollment for a student" do
    assert_difference -> { Enrollment.count }, 1 do
      enroll(@course.id)
    end

    enrollment = Enrollment.find_by!(user: @student, course: @course)
    assert_response :created
    assert_equal "active", enrollment.status
    assert_equal %w[course_id enrolled_at id status], json["data"].keys.sort
    assert_equal enrollment.id, json["data"]["id"]
    assert_equal @course.id, json["data"]["course_id"]
    assert_equal "active", json["data"]["status"]
  end

  test "returns 200 and changes nothing when the enrollment is already active" do
    existing = create(:enrollment, user: @student, course: @course, enrolled_at: 1.day.ago)
    original_enrolled_at = existing.enrolled_at

    assert_no_difference -> { Enrollment.count } do
      enroll(@course.id)
    end

    assert_response :ok
    assert_equal original_enrolled_at, existing.reload.enrolled_at
    assert_equal existing.id, json["data"]["id"]
  end

  %i[revoked expired completed].each do |previous_status|
    test "reactivates the same enrollment when it is #{previous_status}" do
      existing = create(:enrollment, user: @student, course: @course)
      existing.update_columns(status: Enrollment.statuses[previous_status], expired_at: 1.day.from_now)

      assert_no_difference -> { Enrollment.count } do
        enroll(@course.id)
      end

      assert_response :created
      assert_equal "active", existing.reload.status
    end
  end

  test "forbids a teacher from enrolling" do
    teacher = create(:user, :teacher)

    assert_no_difference -> { Enrollment.count } do
      enroll(@course.id, user: teacher)
    end

    assert_response :forbidden
    assert_equal "forbidden", error_code
  end

  test "returns invalid params when the course id is not a number" do
    enroll("abc")

    assert_response :unprocessable_entity
    assert_equal "invalid_params", error_code
  end

  test "returns validation failed when the enrollment cannot be saved" do
    with_invalid_enrollment do
      assert_no_difference -> { Enrollment.count } do
        enroll(@course.id)
      end
    end

    assert_response :unprocessable_entity
    assert_equal "validation_failed", error_code
    assert_equal "forced invalid", json["errors"].first["message"]
  end

  test "returns not found for a course that does not exist" do
    enroll(0)

    assert_response :not_found
    assert_equal "not_found", error_code
  end

  test "returns not found for an unpublished course" do
    draft_course = create(:course)

    enroll(draft_course.id)

    assert_response :not_found
    assert_equal "not_found", error_code
  end
end
