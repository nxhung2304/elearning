def create_roles
  puts "\n== Creating roles =="

  Role::CODES.each do |code|
    role = Role.find_or_create_by!(code: code) do |r|
      r.name = code.capitalize
    end

    puts "✓ Role: #{role.code}"
  end
end

def create_users
  puts "\n== Creating users =="

  users = [
    { email: "admin@example.com", name: "Admin User", role: "admin" },
    { email: "teacher@example.com", name: "Teacher User", role: "teacher" },
    { email: "teacher.alice@example.com", name: "Alice Nguyen", role: "teacher" },
    { email: "teacher.bob@example.com", name: "Bob Tran", role: "teacher" },
    { email: "teacher.nameless@example.com", name: nil, role: "teacher" },
    { email: "student@example.com", name: "Student User", role: "student" },
    { email: "user@gmail.com", name: "Student User", role: "student" },
    { email: "student.new@example.com", name: "New Student", role: "student" },
    { email: "student.busy@example.com", name: "Busy Student", role: "student" },
    { email: "student.finisher@example.com", name: "Finisher Student", role: "student" },
    { email: "student.nameless@example.com", name: nil, role: "student" },
    { email: "student.suspended@example.com", name: "Suspended Student", role: "student", status: "suspended" },
    { email: "student.inactive@example.com", name: "Inactive Student", role: "student", status: "inactive" }
  ]

  roles_by_code = Role.all.index_by(&:code)

  users.each do |params|
    role_code = params[:role]

    user = User.find_or_create_by!(email: params[:email]) do |u|
      u.name = params[:name]
      u.password = "password"
      u.password_confirmation = "password"
      u.status = params.fetch(:status, "active")
    end

    unless user.roles.exists?(code: role_code)
      user.roles << roles_by_code[role_code]
      puts "✓ Assigned role '#{role_code}' to #{user.email}"
    end

    puts "✓ User: #{user.email}"
  end
end

def create_course_categories
  puts "\n== Creating course categories =="

  category_names_by_parent = {
    nil => [ "Programming", "Mobile Development", "Web Development", "Data Science", "Design", "Business", "Languages", "Empty Category" ],
    "Programming" => [ "Ruby", "Python", "JavaScript" ],
    "Mobile Development" => [ "Flutter", "iOS" ],
    "Web Development" => [ "Frontend", "Backend" ],
    "Data Science" => [ "Machine Learning" ]
  }

  category_names_by_parent.each do |parent_name, names|
    parent = parent_name && CourseCategory.find_by!(name: parent_name)

    names.each do |name|
      category = CourseCategory.find_or_create_by!(name: name) { |c| c.parent = parent }
      puts "✓ Category: #{category.name}"
    end
  end
end

PUBLISHED_COURSES = [
  [ "Ruby on Rails for Beginners", "Programming", :beginner, 99.99, 12, :english, 1 ],
  [ "Ruby Fundamentals", "Ruby", :beginner, 29.0, 10, :english, 2 ],
  [ "Metaprogramming in Ruby", "Ruby", :advanced, 79.5, 14, :english, 3 ],
  [ "Testing Rails with Minitest", "Ruby", :intermediate, 49.0, 9, :english, 4 ],
  [ "Python for Absolute Beginners", "Python", :beginner, 0, 8, :english, 5 ],
  [ "Python Automation Scripts", "Python", :intermediate, 39.99, 11, :english, 6 ],
  [ "Python Lập Trình Cơ Bản", "Python", :beginner, 19.0, 10, :vietnamese, 7 ],
  [ "Asynchronous Python", "Python", :advanced, 89.0, 12, :english, 8 ],
  [ "JavaScript Essentials", "JavaScript", :beginner, 24.99, 15, :english, 9 ],
  [ "Modern JavaScript ES2024", "JavaScript", :intermediate, 44.0, 10, :english, 10 ],
  [ "TypeScript Deep Dive", "JavaScript", :advanced, 119.0, 18, :english, 11 ],
  [ "JavaScript Cho Người Mới", "JavaScript", :beginner, 0, 7, :vietnamese, 12 ],
  [ "Data Structures and Algorithms", "Programming", :intermediate, 59.0, 20, :english, 13 ],
  [ "Clean Code Principles", "Programming", :intermediate, 34.5, 8, :english, 14 ],
  [ "Git and GitHub Crash Course", "Programming", :beginner, 0, 6, :english, 15 ],
  [ "Design Patterns in Practice", "Programming", :advanced, 129.99, 16, :english, 16 ],
  [ "Flutter for Beginners", "Flutter", :beginner, 49.99, 14, :english, 17 ],
  [ "Flutter State Management", "Flutter", :intermediate, 69.0, 12, :english, 18 ],
  [ "Flutter Animations Masterclass", "Flutter", :advanced, 99.0, 10, :english, 19 ],
  [ "Lập Trình Flutter Từ Đầu", "Flutter", :beginner, 29.0, 16, :vietnamese, 20 ],
  [ "SwiftUI Basics", "iOS", :beginner, 54.0, 12, :english, 21 ],
  [ "iOS App Architecture", "iOS", :advanced, 139.0, 15, :english, 22 ],
  [ "Mobile UX Fundamentals", "Mobile Development", :beginner, 19.99, 6, :english, 23 ],
  [ "Publishing Apps to the Stores", "Mobile Development", :intermediate, 24.0, 5, :english, 24 ],
  [ "HTML and CSS from Scratch", "Frontend", :beginner, 0, 9, :english, 25 ],
  [ "Responsive Layouts with Tailwind", "Frontend", :intermediate, 35.0, 8, :english, 26 ],
  [ "React in Depth", "Frontend", :advanced, 109.0, 20, :english, 27 ],
  [ "Hotwire for Rails Developers", "Frontend", :intermediate, 64.0, 10, :english, 28 ],
  [ "Building REST APIs", "Backend", :intermediate, 59.99, 12, :english, 29 ],
  [ "PostgreSQL Performance Tuning", "Backend", :advanced, 94.0, 11, :english, 30 ],
  [ "Authentication and Security Basics", "Backend", :beginner, 39.0, 9, :english, 31 ],
  [ "Free Intro to Web Development", "Web Development", :intermediate, 0, 5, :english, 32 ],
  [ "Full-Stack Project Bootcamp", "Web Development", :advanced, 199.0, 24, :english, 33 ],
  [ "Lập Trình Web Cơ Bản", "Web Development", :beginner, 15.0, 10, :vietnamese, 34 ],
  [ "Statistics for Data Science", "Data Science", :beginner, 44.0, 12, :english, 35 ],
  [ "Data Analysis with Pandas", "Data Science", :intermediate, 54.0, 10, :english, 36 ],
  [ "Machine Learning Foundations", "Machine Learning", :beginner, 79.0, 14, :english, 37 ],
  [ "Deep Learning with PyTorch", "Machine Learning", :advanced, 159.0, 18, :english, 38 ],
  [ "UI Design Basics", "Design", :beginner, 0, 7, :english, 39 ],
  [ "Design Systems in Figma", "Design", :intermediate, 74.0, 9, :english, 40 ],
  [ "Product Management 101", "Business", :beginner, 49.0, 8, :english, 41 ],
  [ "Agile and Scrum in Practice", "Business", :intermediate, 36.0, 6, :english, 42 ],
  [ "Startup Finance Essentials", "Business", :advanced, 89.99, 10, :english, 43 ],
  [ "English for Developers", "Languages", :beginner, 0, 12, :english, 44 ],
  [ "Technical Writing", "Languages", :intermediate, 28.0, 7, :english, 45 ],
  [ "Tiếng Anh Giao Tiếp Công Sở", "Languages", :intermediate, 32.0, 10, :vietnamese, 46 ],
  [ "Docker for Developers", "Backend", :intermediate, 57.0, 9, :english, 47 ],
  [ "CI/CD with GitHub Actions", "Programming", :intermediate, 45.0, 8, :english, 48 ],
  [ "Linux Command Line Basics", "Programming", :beginner, 0, 8, :english, 49 ],
  [ "Prompt Engineering for Developers", "Data Science", :beginner, 25.0, 6, :english, 50 ]
].freeze

OTHER_STATUS_COURSES = [
  [ "Flutter Advanced", "Flutter", :advanced, 149.99, 20, :english, :draft ],
  [ "Draft: Kotlin Coroutines", "Programming", :advanced, 89.0, 10, :english, :draft ],
  [ "Draft: Rust for Rubyists", "Programming", :intermediate, 69.0, 12, :english, :draft ],
  [ "Draft: Free Design Sprint", "Design", :beginner, 0, 4, :english, :draft ],
  [ "Archived: jQuery Essentials", "JavaScript", :beginner, 19.0, 8, :english, :archived ],
  [ "Archived: Rails 4 Legacy Apps", "Ruby", :intermediate, 29.0, 10, :english, :archived ],
  [ "Discarded: Old PHP Course", "Backend", :beginner, 9.0, 6, :english, :discarded ],
  [ "Discarded: Unfinished Swift Course", "iOS", :intermediate, 39.0, 7, :english, :discarded ]
].freeze

SECTION_TITLES = [ "Getting Started", "Core Concepts", "Hands-on Projects" ].freeze
PUBLISH_HOUR = 9
SHORT_COURSE_MAX_LESSONS = 8
SHORT_COURSE_SECTION_COUNT = 2
LONG_COURSE_SECTION_COUNT = 3

def create_courses
  puts "\n== Creating courses =="

  teachers = User.teachers.order(:id).to_a
  categories = CourseCategory.all.index_by(&:name)

  PUBLISHED_COURSES.each_with_index do |(title, category_name, level, price, total_lessons, language, days_ago), index|
    course = upsert_course(title: title, category: categories[category_name], teacher: teachers[index % teachers.size], level: level, price: price, total_lessons: total_lessons, language: language, status: :published)
    course.update_columns(published_at: days_ago.days.ago.change(hour: PUBLISH_HOUR))
    puts "✓ Published course: #{course.title}"
  end

  OTHER_STATUS_COURSES.each_with_index do |(title, category_name, level, price, total_lessons, language, status), index|
    course = upsert_course(title: title, category: categories[category_name], teacher: teachers[index % teachers.size], level: level, price: price, total_lessons: total_lessons, language: language, status: status == :discarded ? :published : status)
    course.discard if status == :discarded && course.kept?
    puts "✓ #{status.to_s.capitalize} course: #{course.title}"
  end
end

def upsert_course(title:, category:, teacher:, level:, price:, total_lessons:, language:, status:)
  course = Course.find_or_initialize_by(title: title)
  course.assign_attributes(
    description: "#{title}: a hands-on course with practical examples and exercises.",
    category: category,
    teacher: teacher,
    level: level,
    price: price,
    total_lessons: total_lessons,
    language: language,
    status: status
  )
  course.save!
  course
end

def create_course_contents
  puts "\n== Creating sections and lessons =="

  Course.by_published.find_each do |course|
    lesson_counts = split_lessons_into_sections(course.total_lessons)

    lesson_counts.each_with_index do |lesson_count, section_index|
      section = Section.find_or_create_by!(course: course, title: SECTION_TITLES[section_index])

      lesson_count.times do |lesson_index|
        title = "#{SECTION_TITLES[section_index]} - Lesson #{lesson_index + 1}"

        Lesson.find_or_create_by!(section: section, title: title) do |lesson|
          lesson.lesson_type = :text
          lesson.content = "Reading material for #{course.title}: #{title}."
          lesson.is_published = true
          lesson.is_preview = section_index.zero? && lesson_index.zero?
        end
      end
    end

    puts "✓ Contents: #{course.title} (#{course.total_lessons} lessons)"
  end
end

def split_lessons_into_sections(total_lessons)
  section_count = total_lessons <= SHORT_COURSE_MAX_LESSONS ? SHORT_COURSE_SECTION_COUNT : LONG_COURSE_SECTION_COUNT
  base, remainder = total_lessons.divmod(section_count)

  Array.new(section_count) { |index| base + (index < remainder ? 1 : 0) }
end

ENROLLMENT_PLANS = [
  { status: :active, completed_fraction: 0.25 },
  { status: :active, completed_fraction: 0.5 },
  { status: :active, completed_fraction: 0.75 },
  { status: :active, completed_fraction: 0.1 },
  { status: :active, completed_fraction: 0.9 },
  { status: :completed, completed_fraction: 1.0 },
  { status: :completed, completed_fraction: 1.0 },
  { status: :expired, completed_fraction: 0.4 },
  { status: :revoked, completed_fraction: 0.2 },
  { status: :active, completed_fraction: 0.0 }
].freeze

ENROLLMENT_COURSE_STRIDE = 7
ENROLLMENT_STUDENT_STRIDE = 3
ENROLLMENT_CYCLE_LENGTH = 5
ENROLLMENT_CYCLE_THRESHOLD = 2
FIRST_ENROLLMENT_DAYS_AGO = 45
ENROLLMENT_DAYS_AGO_STEP = 2
EXPIRY_AFTER_DAYS = 30
COMPLETION_AFTER_DAYS = 14
FULL_PERCENTAGE = 100.0

def create_enrollments
  puts "\n== Creating enrollments and progress =="

  students = User.joins(:roles).where(roles: { code: Role::STUDENT }).order(:id).to_a
  courses = Course.by_published.order(:id).to_a

  students.each_with_index do |student, student_index|
    enrolled_count = 0

    courses.each_with_index do |course, course_index|
      next unless (course_index * ENROLLMENT_COURSE_STRIDE + student_index * ENROLLMENT_STUDENT_STRIDE) % ENROLLMENT_CYCLE_LENGTH < ENROLLMENT_CYCLE_THRESHOLD

      plan = ENROLLMENT_PLANS[(course_index + student_index) % ENROLLMENT_PLANS.size]
      enroll_with_progress(student, course, plan, days_ago: FIRST_ENROLLMENT_DAYS_AGO + course_index * ENROLLMENT_DAYS_AGO_STEP)
      enrolled_count += 1
    end

    puts "✓ #{student.email}: #{enrolled_count} enrollments"
  end
end

def enroll_with_progress(student, course, plan, days_ago:)
  enrolled_at = days_ago.days.ago

  enrollment = Enrollment.find_or_create_by!(user: student, course: course) do |e|
    e.status = plan[:status]
    e.enrolled_at = enrolled_at
    e.expired_at = enrolled_at + EXPIRY_AFTER_DAYS.days if plan[:status] == :expired
  end

  lessons = Lesson.joins(:section).where(sections: { course_id: course.id }).order("sections.position, lessons.position").to_a
  completed_count = (lessons.size * plan[:completed_fraction]).round
  completed_count = 1 if plan[:completed_fraction].positive? && completed_count.zero?

  lessons.first(completed_count).each do |lesson|
    LessonProgress.find_or_create_by!(enrollment: enrollment, lesson: lesson) { |lp| lp.completed = true }
  end

  percentage = lessons.empty? ? 0 : (completed_count * FULL_PERCENTAGE / lessons.size).round(2)
  enrollment.course_progress.update_columns(
    progress_percentage: percentage,
    completed_lessons_count: completed_count,
    completed_at: percentage == FULL_PERCENTAGE ? enrolled_at + COMPLETION_AFTER_DAYS.days : nil
  )
end

create_roles
create_users if Rails.env.development? || Rails.env.test?
create_course_categories
create_courses
create_course_contents
create_enrollments

puts "\n== Seed completed successfully =="
