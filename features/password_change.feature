Feature: Password Change
  As a registered user
  I want to change my password
  So that I can maintain the security of my account

  Background:
    Given a user exists with email "jane@example.com" and password "Secret123"

  Scenario: Successfully change password with correct old password
    Given I am logged in
    When I navigate to the profile edit page
    And I fill in the password change form with:
      | Field            | Value          |
      | Old Password     | Secret123      |
      | New Password     | NewSecret456   |
      | Confirm Password | NewSecret456   |
    When I submit the password change form
    Then I should see a password change success message
    And I should be able to login with the new password

  Scenario: Reject password change with wrong old password
    Given I am logged in
    When I navigate to the profile edit page
    And I fill in the password change form with:
      | Field            | Value          |
      | Old Password     | WrongPass123   |
      | New Password     | NewSecret456   |
      | Confirm Password | NewSecret456   |
    When I submit the password change form
    Then I should see an error message "Old password is incorrect"
    And the password should not be changed

  Scenario: Reject password change when new password is weak
    Given I am logged in
    When I navigate to the profile edit page
    And I fill in the password change form with:
      | Field            | Value      |
      | Old Password     | Secret123  |
      | New Password     | weak       |
      | Confirm Password | weak       |
    When I submit the password change form
    Then I should see a password strength validation error

  Scenario: Reject password change when passwords don't match
    Given I am logged in
    When I navigate to the profile edit page
    And I fill in the password change form with:
      | Field            | Value          |
      | Old Password     | Secret123      |
      | New Password     | NewSecret456   |
      | Confirm Password | DifferentPass7 |
    When I submit the password change form
    Then I should see an error message about password confirmation mismatch

  Scenario: Password change form requires all fields
    Given I am logged in
    When I navigate to the profile edit page
    And I view the password change section
    Then I should see a field for old password
    And I should see a field for new password
    And I should see a field for confirm password
