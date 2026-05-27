module Transactions
  class Apply < ApplicationInteractor
    validate :required_transaction_data_present

    def call
      ActiveRecord::Base.transaction do
        context.user.update!(
          points_balance: context.user.points_balance - context.redeemed_points.to_i + context.points,
          tier_points: context.user.tier_points + context.points
        )
        context.transaction = context.user.transactions.create!(transaction_attributes)
      end
      broadcast_dashboard_update
    rescue ActiveRecord::RecordInvalid => e
      context.fail!(error: e.record.errors.full_messages.to_sentence)
    end

    private

    def required_transaction_data_present
      errors.add(:base, "Missing transaction data") if %i[user amount order_number points eligible_amount].any? { |attribute| context.public_send(attribute).blank? }
    end

    def broadcast_dashboard_update
      Turbo::StreamsChannel.broadcast_replace_to(
        [context.user, :dashboard],
        target: "dashboard_balance",
        partial: "dashboard/balance",
        locals: context.user.dashboard_snapshot
      )
      Turbo::StreamsChannel.broadcast_prepend_to(
        [context.user, :dashboard],
        target: "dashboard_transactions",
        partial: "dashboard/transaction",
        locals: { transaction: context.transaction }
      )
    end

    def transaction_attributes
      {
        title: "Order ##{context.order_number}",
        description: context.description.presence || "Transaction webhook processed",
        points: context.points,
        status: "Completed",
        source: "purchase",
        order_number: context.order_number,
        purchase_amount: context.amount,
        eligible_amount: context.eligible_amount,
        redeemed_points: context.redeemed_points.to_i
      }
    end
  end
end
