# frozen_string_literal: true

module Api
  module V1
    class Enrollments < Api::Base
      resource :courses do
        params do
          requires :id, type: Integer, desc: "Course ID"
        end
        route_param :id, requirements: %r{[^/]+} do
          resource :enrollments do
            post do
              authenticate!

              course = Course.by_published.find_by!(id: params[:id])

              enrollment = course.enrollments.find_or_initialize_by(user: current_user)

              if enrollment.persisted? && enrollment.active?
                status 200
                return present :data, enrollment, with: EnrollmentEntity
              end

              enrollment.activate
              authorize! :create, enrollment
              enrollment.save!

              status 201
              return present :data, enrollment, with: EnrollmentEntity
            end
          end
        end
      end
    end
  end
end
