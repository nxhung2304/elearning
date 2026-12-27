require "test_helper"

class Api::V1::CourseDetailTest < ActionDispatch::IntegrationTest
  setup do
    @student = create(:user, :student)
    @course = create(:course, :published)
  end

  def get_course(course_id, user: @student)
    headers = user ? { "Authorization" => "Bearer #{issue_access_token(user)}" } : {}
    get "/api/v1/courses/#{course_id}", headers: headers
  end

  def issue_access_token(user)
    access_token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    access_token
  end

  def json
    JSON.parse(response.body)
  end

  def error_code
    json["errors"].first["code"]
  end

  test "requires a token" do
    get_course(@course.id, user: nil)

    assert_response :unauthorized
    assert_equal "unauthorized", error_code
  end

  %i[inactive suspended deleted].each do |status|
    test "returns unauthorized for a valid token of a user who is #{status}" do
      access_token = issue_access_token(@student)
      @student.update!(status: status)

      get "/api/v1/courses/#{@course.id}", headers: { "Authorization" => "Bearer #{access_token}" }

      assert_response :unauthorized
      assert_equal({ "errors" => [ { "code" => "unauthorized", "message" => "Unauthorized" } ] }, json)
    end
  end

  test "returns not found for a course that does not exist" do
    get_course(0)

    assert_response :not_found
    assert_equal "not_found", error_code
  end

  test "returns not found for an unpublished course" do
    get_course(create(:course).id)

    assert_response :not_found
    assert_equal "not_found", error_code
  end

  test "returns not found for a discarded course" do
    @course.discard

    get_course(@course.id)

    assert_response :not_found
    assert_equal "not_found", error_code
  end

  test "returns invalid params when the id is not a number" do
    get_course("abc")

    assert_response :unprocessable_entity
    assert_equal "invalid_params", error_code
  end

  test "returns the documented fields" do
    get_course(@course.id)

    assert_response :ok
    assert_equal %w[category description enrolled id level price sections slug teacher title total_lessons], json.keys.sort
    assert_equal({ "id" => @course.category.id, "name" => @course.category.name }, json["category"])
    assert_equal({ "id" => @course.teacher.id, "name" => @course.teacher.name }, json["teacher"])
  end

  test "returns sections and lessons ordered by position" do
    second_section = create(:section, course: @course, position: 2)
    first_section = create(:section, course: @course, position: 1)
    second_lesson = create(:lesson, section: first_section, position: 2)
    first_lesson = create(:lesson, section: first_section, position: 1)

    get_course(@course.id)

    assert_equal [ first_section.id, second_section.id ], json["sections"].map { |section| section["id"] }
    assert_equal [ first_lesson.id, second_lesson.id ], json["sections"].first["lessons"].map { |lesson| lesson["id"] }
    assert_equal %w[duration_seconds id is_preview lesson_type position title], json["sections"].first["lessons"].first.keys.sort
  end

  test "hides discarded sections, discarded lessons and unpublished lessons" do
    section = create(:section, course: @course, position: 1)
    visible_lesson = create(:lesson, section: section, position: 1)
    create(:lesson, section: section, position: 2, is_published: false)
    create(:lesson, section: section, position: 3, discarded_at: Time.current)
    create(:section, :discarded, course: @course, position: 2)

    get_course(@course.id)

    assert_equal [ section.id ], json["sections"].map { |item| item["id"] }
    assert_equal [ visible_lesson.id ], json["sections"].first["lessons"].map { |lesson| lesson["id"] }
  end

  test "returns a section without lessons as an empty list" do
    create(:section, course: @course)

    get_course(@course.id)

    assert_equal [], json["sections"].first["lessons"]
  end

  test "enrolled is false without an enrollment" do
    get_course(@course.id)

    assert_equal false, json["enrolled"]
  end

  test "enrolled is true with an active enrollment" do
    create(:enrollment, user: @student, course: @course)

    get_course(@course.id)

    assert_equal true, json["enrolled"]
  end

  %i[revoked expired completed].each do |status|
    test "enrolled is false when the enrollment is #{status}" do
      enrollment = create(:enrollment, user: @student, course: @course)
      enrollment.update_columns(status: Enrollment.statuses[status], expired_at: 1.day.from_now)

      get_course(@course.id)

      assert_equal false, json["enrolled"]
    end
  end

  test "enrolled is false when the enrollment is discarded" do
    create(:enrollment, user: @student, course: @course).discard

    get_course(@course.id)

    assert_equal false, json["enrolled"]
  end
end
