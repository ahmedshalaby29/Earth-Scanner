defmodule Agileproject.Payment.MockPaymentService do
  @moduledoc """
  Mock payment service for testing and development.
  Simulates payment processing without actual payment gateway integration.
  """

  @doc """
  Process a mock payment.

  Returns:
  - `{:ok, transaction_id}` for successful payments
  - `{:error, reason}` for failed payments

  ## Examples

      iex> MockPaymentService.process_payment(%{amount: 100.00, payment_method: "credit_card"})
      {:ok, "TXN-MOCK-ABC123..."}

      iex> MockPaymentService.process_payment(%{amount: 0, payment_method: "credit_card"})
      {:error, "Invalid amount"}
  """
  def process_payment(payment_params) do
    amount = payment_params[:amount] || payment_params["amount"]
    payment_method = payment_params[:payment_method] || payment_params["payment_method"]

    cond do
      is_nil(amount) or amount <= 0 ->
        {:error, "Invalid amount"}

      is_nil(payment_method) ->
        {:error, "Payment method required"}

      # Simulate successful payment
      true ->
        transaction_id = generate_transaction_id()
        # Simulate processing delay (reduced for better UX)
        Process.sleep(100)
        {:ok, transaction_id}
    end
  end

  @doc """
  Verify a payment transaction (mock implementation)
  """
  def verify_transaction(transaction_id) do
    cond do
      is_nil(transaction_id) or transaction_id == "" ->
        {:error, "Invalid transaction ID"}

      String.starts_with?(transaction_id, "TXN-MOCK-") ->
        {:ok,
         %{
           transaction_id: transaction_id,
           status: "completed",
           verified_at: DateTime.utc_now()
         }}

      true ->
        {:error, "Transaction not found"}
    end
  end

  @doc """
  Refund a payment (mock implementation)
  """
  def refund_payment(transaction_id, amount) do
    cond do
      is_nil(transaction_id) ->
        {:error, "Invalid transaction ID"}

      is_nil(amount) or amount <= 0 ->
        {:error, "Invalid refund amount"}

      String.starts_with?(transaction_id, "TXN-MOCK-") ->
        refund_id = generate_refund_id()

        {:ok,
         %{
           refund_id: refund_id,
           original_transaction_id: transaction_id,
           amount: amount,
           status: "refunded",
           refunded_at: DateTime.utc_now()
         }}

      true ->
        {:error, "Transaction not found"}
    end
  end

  defp generate_transaction_id do
    ("TXN-MOCK-" <>
       :crypto.strong_rand_bytes(12))
    |> Base.encode16()
    |> String.upcase()
  end

  defp generate_refund_id do
    ("REF-MOCK-" <>
       :crypto.strong_rand_bytes(12))
    |> Base.encode16()
    |> String.upcase()
  end
end
