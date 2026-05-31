class ExpirePointsJob < ApplicationJob
  def perform
    Loyalty::ExpirePoints.call
  end
end
