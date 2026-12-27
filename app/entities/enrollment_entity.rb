class EnrollmentEntity < Grape::Entity
  expose :id, documentation: { type: "Integer", desc: "Enrollment ID" }
  expose :course_id, documentation: { type: "Integer", desc: "Course ID" }
  expose :status, documentation: { type: "String", desc: "Enrollment status" }
  expose :enrolled_at, documentation: { type: "DateTime", desc: "Enrollment date" }
end
