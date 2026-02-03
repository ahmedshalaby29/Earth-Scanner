defmodule Agileproject.Accounts.UserTest do
  use Agileproject.DataCase

  alias Agileproject.Accounts.User

  describe "changeset/2" do
    @valid_attrs %{
      username: "johndoe",
      email: "john@example.com",
      password: "SecurePass123",
      password_confirmation: "SecurePass123",
      name: "John",
      last_name: "Doe",
      birthdate: ~D[1990-01-15],
      nationality: "American",
      address: "123 Main St",
      phone: "+1234567890"
    }

    test "validates invalid password returns validation message" do
      attrs = Map.put(@valid_attrs, :password, "weak")
      changeset = User.changeset(%User{}, attrs)
      refute changeset.valid?
      assert errors_on(changeset).password != []
    end

    test "hashes password on valid changeset" do
      changeset = User.changeset(%User{}, @valid_attrs)
      assert changeset.valid?
      assert changeset.changes.password_hash != nil
      assert changeset.changes.password_hash != @valid_attrs.password
    end
  end
end
