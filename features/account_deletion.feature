Feature: Account Deletion
  As a registered user
  I want to delete my account and all associated data
  So that I can permanently remove my information from the system

  Background:
    Given the app is running
    And a user exists with email "jane@example.com" and password "Secret123"

  Scenario: User navigates to account deletion page
    Given I am logged in
    When I navigate to the profile edit page
    Then I should see the danger zone section
    When I click the delete account button
    Then I should be on the account deletion page

  Scenario: Delete button is disabled without confirmation
    Given I am logged in
    When I navigate to the account deletion page
    Then I should see the deletion warning
    And the delete account button should be disabled

  Scenario: Delete button is enabled with correct confirmation
    Given I am logged in
    When I navigate to the account deletion page
    And I type "DELETE" in the confirmation field
    Then the delete account button should be enabled

  Scenario: Confirmation is case-insensitive
    Given I am logged in
    When I navigate to the account deletion page
    And I type "delete" in the confirmation field
    Then the delete account button should be enabled

  Scenario: User cancels account deletion
    Given I am logged in
    When I navigate to the account deletion page
    And I click the cancel button
    Then I should be redirected to the profile edit page
    And my account should still exist

  Scenario: User successfully deletes account
    Given I am logged in
    When I navigate to the account deletion page
    And I type "DELETE" in the confirmation field
    And I click the delete my account button
    Then I should be logged out
    And my account should no longer exist

  Scenario: User tries to delete with wrong confirmation text
    Given I am logged in
    When I navigate to the account deletion page
    And I type "REMOVE" in the confirmation field
    Then the delete account button should be disabled
