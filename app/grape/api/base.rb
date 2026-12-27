# frozen_string_literal: true

module Api
  class Base < Grape::API
    format :json
    default_format :json
    prefix :api

    rescue_from Grape::Exceptions::ValidationErrors do |error|
      error!(Api::ErrorCodes.body(Api::ErrorCodes::INVALID_PARAMS, error.message), 422)
    end

    rescue_from ActiveRecord::RecordNotFound do |error|
      error!(Api::ErrorCodes.body(Api::ErrorCodes::NOT_FOUND, "#{error.model || 'Resource'} not found"), 404)
    end

    rescue_from CanCan::AccessDenied do
      error!(Api::ErrorCodes.body(Api::ErrorCodes::FORBIDDEN, "Forbidden"), 403)
    end

    rescue_from ActiveRecord::RecordInvalid do |error|
      error!(Api::ErrorCodes.body(Api::ErrorCodes::VALIDATION_FAILED, error.record.errors.full_messages.to_sentence), 422)
    end

    rescue_from :all do |error|
      error!(Api::ErrorCodes.body(Api::ErrorCodes::INTERNAL_ERROR, error.message), 500)
    end

    mount Api::V1::Base

    helpers do
      include Pagy::Backend

      def current_user
        catch(:warden) do
          @current_user ||= env["warden"].authenticate(scope: :user)
        end

        @current_user
      end

      def authenticate!
        error!(Api::ErrorCodes.body(Api::ErrorCodes::UNAUTHORIZED, "Unauthorized"), 401) unless current_user
      end

      def current_ability
        @current_ability ||= Ability.new(current_user)
      end

      def authorize!(action, subject)
        current_ability.authorize!(action, subject)
      end


      def present_paginated(resource, with:)
        pagy, records = pagy(resource)

        present :data, records, with: with
        present :meta, { page: pagy.page, per_page: pagy.limit, total_pages: pagy.pages, total_count: pagy.count }
      end
    end

    if ENV["SWAGGER_ENABLED"] == "true"
      add_swagger_documentation(
        api_version: "v1",
        base_path: "/",
        mount_path: "/swagger_doc",
        info: { title: "API" }
      )
    end
  end
end
