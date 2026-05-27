require "rails_helper"

RSpec.describe "API V1 Transactions", type: :request do
  describe "POST /api/v1/transactions" do
    it "processes a purchase transaction and applies loyalty points" do
      tier = create(:tier, bonus_rate: 10)
      user = create(:user, tier:, points_balance: 50, tier_points: 100)

      post "/api/v1/transactions",
           params: {
             transaction: {
               user_id: user.id,
               amount: 100,
               redeemed_points: 10,
               order_number: "LC-3001",
               description: "API purchase"
             }
           },
           as: :json

      expect(response).to have_http_status(:created)

      body = JSON.parse(response.body)

      expect(body.dig("transaction", "order_number")).to eq("LC-3001")
      expect(body.dig("transaction", "points")).to eq(9)
      expect(body.dig("user", "points_balance")).to eq(49)
      expect(body.dig("user", "tier_points")).to eq(109)
    end

    it "returns a validation error when redeemed points exceed the user's balance" do
      user = create(:user, points_balance: 5)

      post "/api/v1/transactions",
           params: {
             transaction: {
               user_id: user.id,
               amount: 100,
               redeemed_points: 10,
               order_number: "LC-3002"
             }
           },
           as: :json

      expect(response).to have_http_status(:unprocessable_content)

      body = JSON.parse(response.body)

      expect(body["error"]).to eq("Redeemed points cannot exceed available balance")
    end
  end
end
