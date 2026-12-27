# frozen_string_literal: true

class CourseDetailEntity < CoursesEntity
  expose :description, documentation: { type: "String" }

  expose :enrolled do |course, options|
    user = options[:current_user]

    user.present? && user.kept? && course.enrollment_for(user).present?
  end

  expose :sections, using: SectionEntity, documentation: { type: "Array", desc: "List of sections" } do |course|
    course.sections.select(&:kept?).sort_by(&:position)
  end
end
