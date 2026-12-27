class LessonEntity < Grape::Entity
  expose :id
  expose :title
  expose :lesson_type
  expose :duration_seconds
  expose :is_preview
  expose :position

  unexpose :created_at
  unexpose :updated_at
end
