class SectionEntity < Grape::Entity
  expose :id, documentation: { type: "Integer" }
  expose :title, documentation: { type: "String" }
  expose :position, documentation: { type: "Integer" }
  expose :duration_seconds, documentation: { type: "Integer" }
  expose :is_preview, documentation: { type: "Boolean" }

  expose :lessons, using: LessonEntity do |section|
    section.lessons.kept.order(:position)
  end

  unexpose :created_at
  unexpose :updated_at
end
