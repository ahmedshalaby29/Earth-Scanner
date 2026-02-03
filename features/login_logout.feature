Feature: User can log in and log out
  As a registered user
  I want to log in and log out securely
  So that I can access or exit my account safely

  Background:
    Given a user exists with email "jane@example.com" and password "Secret123"

  Scenario: Valid login → dashboard access
    When I open the login page
    And I fill in the email field with "jane@example.com"
    And I fill in the password field with "Secret123"
    And I press the Sign in button
    Then I should be redirected to the home page

  Scenario: Wrong password → error
    When I open the login page
    And I fill in the email field with "jane@example.com"
    And I fill in the password field with "wrong"
    And I press the Sign in button
    Then I should see "Invalid email or password"

  Scenario: Logout → redirected to home
    Given I am logged in
    When I open the home page
    And I press the Logout button
    Then I should be redirected to the home page


