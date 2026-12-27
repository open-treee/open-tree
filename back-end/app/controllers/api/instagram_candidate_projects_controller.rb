# frozen_string_literal: true

module Api
  class InstagramCandidateProjectsController < BaseController
    include InstagramCandidateSerialization

    PROJECT_LIMIT = 20

    before_action :find_project, only: :show

    def index
      projects = current_admin_user
                 .instagram_candidate_projects
                 .includes(:instagram_candidate_people)
                 .order(created_at: :desc)
                 .limit(PROJECT_LIMIT)
      summaries = projects.filter_map do |project|
        summary = project_summary_json(project)
        summary if summary[:candidate_count].positive?
      end
      render json: summaries
    end

    def show
      render json: project_json(@project)
    end

    private

    def find_project
      @project = current_admin_user.instagram_candidate_projects.find(params[:id])
    end
  end
end
