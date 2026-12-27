class SectionEntity < Grape::Entity
  expose :id, documentation: { type: "Integer" }
  expose :title, documentation: { type: "String" }
  expose :position, documentation: { type: "Integer" }

  expose :lessons, using: LessonEntity do |section|
    section.lessons.select { |lesson| lesson.kept? && lesson.is_published }.sort_by(&:position)
  end

  unexpose :created_at
  unexpose :updated_at
end
