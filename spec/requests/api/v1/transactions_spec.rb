require "rails_helper"

RSpec.describe "API V1 Transactions", type: :request do
  describe "POST /api/v1/transactions" do
    let(:tier) { create(:tier, bonus_rate: 10) }
    let(:user) { create(:user, tier:, points_balance: 50, tier_points: 100) }
    let(:user_id) { user.id }
    let(:amount) { 100 }
    let(:redeemed_points) { 10 }
    let(:order_number) { "LC-3001" }
    let(:description) { "API purchase" }
    let(:transaction_params) do
      {
        transaction: {
          user_id: user_id,
          amount: amount,
          redeemed_points: redeemed_points,
          order_number: order_number,
          description: description
        }.compact
      }
    end
    let(:parsed_response) { JSON.parse(response.body) }

    before do
      post "/api/v1/transactions", params: transaction_params, as: :json
    end

    it "processes a purchase transaction and applies loyalty points" do
      expect(response).to have_http_status(:created)

      expect(parsed_response.dig("transaction", "order_number")).to eq("LC-3001")
      expect(parsed_response.dig("transaction", "points")).to eq(9)
      expect(parsed_response.dig("user", "points_balance")).to eq(49)
      expect(parsed_response.dig("user", "tier_points")).to eq(109)
    end

    context "when redeemed points exceed the user's balance" do
      let(:user) { create(:user, points_balance: 5) }
      let(:order_number) { "LC-3002" }

      it "returns a validation error" do
        expect(response).to have_http_status(:unprocessable_content)
        expect(parsed_response["error"]).to eq("Redeemed points cannot exceed available balance")
      end
    end

    context "when the user does not exist" do
      let(:user_id) { 0 }
      let(:redeemed_points) { 0 }
      let(:order_number) { "LC-3003" }
      let(:description) { nil }

      it "returns not found" do
        expect(response).to have_http_status(:not_found)
        expect(parsed_response["error"]).to include("Couldn't find User")
      end
    end
  end
end
