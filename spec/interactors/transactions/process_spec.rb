require "rails_helper"

RSpec.describe Transactions::Process do
  describe ".call" do
    subject(:result) { described_class.call(**call_params) }

    let(:tier) { create(:tier, bonus_rate: bonus_rate) }
    let(:bonus_rate) { 10 }
    let(:user) { create(:user, tier:, points_balance: points_balance, tier_points: tier_points) }
    let(:points_balance) { 100 }
    let(:tier_points) { points_balance }
    let(:amount) { 50 }
    let(:redeemed_points) { nil }
    let(:order_number) { "LC-2001" }
    let(:description) { nil }
    let(:call_params) do
      {
        user: user,
        amount: amount,
        redeemed_points: redeemed_points,
        order_number: order_number,
        description: description
      }.compact
    end

    it "broadcasts dashboard balance and new transaction to the user stream" do
      expect(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
        .with([user, :dashboard], hash_including(target: "dashboard_balance", partial: "dashboard/balance"))
      expect(Turbo::StreamsChannel).to receive(:broadcast_prepend_to)
        .with([user, :dashboard], hash_including(target: "dashboard_transactions", partial: "dashboard/transaction"))

      result
    end

    context "with a purchase transaction" do
      let(:bonus_rate) { 15 }
      let(:amount) { 120.75 }

      it "creates a purchase transaction and updates the user balance" do
        expect(result).to be_success
        expect(result.points).to eq(18)
        expect(user.reload.points_balance).to eq(118)
        expect(user.tier_points).to eq(118)
        expect(result.transaction).to have_attributes(
          user:,
          title: "Order #LC-2001",
          description: "Transaction webhook processed",
          points: 18,
          status: "Completed",
          source: "purchase",
          order_number: "LC-2001"
        )
      end
    end

    context "with a custom transaction description" do
      let(:description) { "Shoes purchase" }
      let(:order_number) { "LC-2002" }

      it "uses the provided description" do
        expect(result).to be_success
        expect(result.transaction.description).to eq("Shoes purchase")
      end
    end

    context "with a current tier cashback rate" do
      let(:bonus_rate) { 25 }
      let(:amount) { 99.99 }
      let(:order_number) { "LC-2003" }

      it "calculates points using that rate" do
        expect(result).to be_success
        expect(result.cashback_rate).to eq(25)
        expect(result.points).to eq(24)
      end
    end

    context "when the user has no assigned tier" do
      let!(:bronze_tier) { create(:tier, name: "Bronze", min_points: 0, bonus_rate: 10) }
      let!(:gold_tier) { create(:tier, name: "Gold", min_points: 2_000, bonus_rate: 20) }
      let(:tier) { nil }
      let(:points_balance) { 2_500 }
      let(:amount) { 100 }
      let(:order_number) { "LC-2004" }

      it "falls back to a tier selected by points balance" do
        expect(result).to be_success
        expect(result.cashback_rate).to eq(20)
        expect(result.points).to eq(20)
      end
    end

    context "when redeemed points are used" do
      let(:tier) { create(:tier, name: "Gold", min_points: 2_000, bonus_rate: 20) }
      let(:points_balance) { 1_000 }
      let(:tier_points) { 2_000 }
      let(:amount) { 1_000 }
      let(:redeemed_points) { 300 }
      let(:order_number) { "LC-2007" }

      it "calculates cashback only from the amount paid after redeemed points" do
        expect(result).to be_success
        expect(result.eligible_amount).to eq(700)
        expect(result.points).to eq(140)
        expect(user.reload.points_balance).to eq(840)
        expect(user.tier_points).to eq(2_140)
        expect(user.tier).to eq(tier)
      end
    end

    context "when redeemed points cover the purchase amount" do
      let(:tier) { create(:tier, name: "Gold", min_points: 2_000, bonus_rate: 20) }
      let(:points_balance) { 500 }
      let(:tier_points) { 2_000 }
      let(:amount) { 500 }
      let(:redeemed_points) { 500 }
      let(:order_number) { "LC-2008" }

      it "does not reduce tier points" do
        expect(result).to be_success
        expect(result.points).to eq(0)
        expect(user.reload.points_balance).to eq(0)
        expect(user.tier_points).to eq(2_000)
        expect(user.tier).to eq(tier)
      end
    end

    context "when required transaction data is missing" do
      let(:user) { create(:user) }
      let(:order_number) { nil }
      let(:amount) { 100 }

      it "fails" do
        expect(result).to be_failure
        expect(result.error).to eq("Missing transaction data")
        expect(user.reload.points_balance).to eq(0)
        expect(Transaction.count).to eq(0)
      end
    end

    context "when the amount is not greater than zero" do
      let(:user) { create(:user) }
      let(:amount) { 0 }
      let(:order_number) { "LC-2005" }

      it "fails" do
        expect(result).to be_failure
        expect(result.error).to eq("Amount must be greater than zero")
        expect(user.reload.points_balance).to eq(0)
        expect(Transaction.count).to eq(0)
      end
    end

    context "when redeemed points exceed the available balance" do
      let(:user) { create(:user, points_balance: 100) }
      let(:amount) { 500 }
      let(:redeemed_points) { 101 }
      let(:order_number) { "LC-2009" }

      it "fails" do
        expect(result).to be_failure
        expect(result.error).to eq("Redeemed points cannot exceed available balance")
        expect(user.reload.points_balance).to eq(100)
        expect(Transaction.count).to eq(0)
      end
    end

    context "when redeemed points exceed the purchase amount" do
      let(:user) { create(:user, points_balance: 200) }
      let(:amount) { 100 }
      let(:redeemed_points) { 101 }
      let(:order_number) { "LC-2010" }

      it "fails" do
        expect(result).to be_failure
        expect(result.error).to eq("Redeemed points cannot exceed purchase amount")
        expect(user.reload.points_balance).to eq(200)
        expect(Transaction.count).to eq(0)
      end
    end

    context "when the user is not persisted" do
      let(:user) { build(:user) }
      let(:amount) { 100 }
      let(:order_number) { "LC-2006" }

      it "fails" do
        expect(result).to be_failure
        expect(result.error).to eq("User must exist")
        expect(Transaction.count).to eq(0)
      end
    end
  end
end