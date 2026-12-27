namespace :api do
  desc "Print real API responses for course detail and enroll as Markdown (test DB, rolled back)"
  task samples: :environment do
    abort "Run with RAILS_ENV=test" unless Rails.env.test?

    require "factory_bot_rails"
    include FactoryBot::Syntax::Methods

    Warden::JWTAuth.config.secret ||= "api-samples-key"
    session = ActionDispatch::Integration::Session.new(Rails.application)

    print_sample = lambda do |title, verb, path, user: nil|
      headers = user ? { "Authorization" => "Bearer #{Warden::JWTAuth::UserEncoder.new.call(user, :user, nil).first}" } : {}
      session.process(verb, path, headers: headers)
      puts "### #{title}", "", "`#{verb.upcase} #{path}` -> #{session.response.status}", "", "```json",
           JSON.pretty_generate(JSON.parse(session.response.body)), "```", ""
    end

    ActiveRecord::Base.transaction do
      student = create(:user, :student)
      teacher = create(:user, :teacher)
      course = create(:course, :published, price: 49.5)
      intro = create(:section, course: course, title: "Introduction", position: 1)
      create(:lesson, :video, section: intro, title: "Welcome", position: 1, is_preview: true, duration_seconds: 120)
      create(:lesson, :text, section: intro, title: "Setup guide", position: 2, is_preview: false)
      create(:lesson, section: intro, title: "Draft lesson", position: 3, is_published: false)
      create(:section, course: course, title: "Empty section", position: 2)
      course_without_sections = create(:course, :published)
      unpublished_course = create(:course)

      print_sample.call("Course detail, not enrolled", "get", "/api/v1/courses/#{course.id}", user: student)
      print_sample.call("Course without sections", "get", "/api/v1/courses/#{course_without_sections.id}", user: student)
      print_sample.call("Enroll, new", "post", "/api/v1/courses/#{course.id}/enrollments", user: student)
      print_sample.call("Course detail, enrolled", "get", "/api/v1/courses/#{course.id}", user: student)
      print_sample.call("Enroll, already enrolled", "post", "/api/v1/courses/#{course.id}/enrollments", user: student)
      print_sample.call("Enroll, teacher (forbidden)", "post", "/api/v1/courses/#{course.id}/enrollments", user: teacher)
      print_sample.call("Missing token", "get", "/api/v1/courses/#{course.id}")
      print_sample.call("Course not found", "get", "/api/v1/courses/0", user: student)
      print_sample.call("Course not published", "get", "/api/v1/courses/#{unpublished_course.id}", user: student)
      print_sample.call("Id is not a number", "get", "/api/v1/courses/abc", user: student)

      raise ActiveRecord::Rollback
    end
  end
end
