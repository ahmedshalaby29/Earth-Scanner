Feature: Profile Update

  Background:
    Given a user exists with email "jane@example.com" and password "Secret123"
    And I am logged in

  Scenario: Update profile name successfully
    When I navigate to the profile edit page
    And I clear the name field
    And I fill in the name field with "Jane Updated"
    And I click the "Save Changes" button
    Then I should see a success message "Profile updated successfully!"
    And my name should be updated to "Jane Updated"

  Scenario: Update profile last name successfully
    When I navigate to the profile edit page
    And I clear the last name field
    And I fill in the last name field with "Smith"
    And I click the "Save Changes" button
    Then I should see a success message "Profile updated successfully!"
    And my last name should be updated to "Smith"

  Scenario: Update both name and last name
    When I navigate to the profile edit page
    And I clear the name field
    And I fill in the name field with "John"
    And I clear the last name field
    And I fill in the last name field with "Doe"
    And I click the "Save Changes" button
    Then I should see a success message "Profile updated successfully!"
    And my name should be updated to "John"
    And my last name should be updated to "Doe"

  Scenario: Update extended profile fields
    When I navigate to the profile edit page
    And I fill in the username field with "updated_user"
    And I fill in the birthdate field with "1992-05-10"
    And I fill in the nationality field with "Canadian"
    And I fill in the address field with "789 Maple Rd"
    And I fill in the phone field with "+15551234567"
    And I click the "Save Changes" button
    Then I should see a success message "Profile updated successfully!"
    And my username should be updated to "updated_user"
    And my birthdate should be updated to "1992-05-10"
    And my nationality should be updated to "Canadian"
    And my address should be updated to "789 Maple Rd"
    And my phone should be updated to "+15551234567"

  Scenario: Update profile without image upload
    When I navigate to the profile edit page
    And I clear the name field
    And I fill in the name field with "No Image User"
    And I click the "Save Changes" button
    Then I should see a success message "Profile updated successfully!"
    And my name should be updated to "No Image User"
    And my profile picture should remain unchanged

  Scenario: Fail to update with empty name
    When I navigate to the profile edit page
    And I clear the name field
    And I click the "Save Changes" button
    Then I should see an error message
    And the name field should show a validation error

  Scenario: Fail to update with empty last name
    When I navigate to the profile edit page
    And I clear the last name field
    And I click the "Save Changes" button
    Then I should see an error message
    And the last name field should show a validation error

  Scenario: Fail to update with name too short
    When I navigate to the profile edit page
    And I clear the name field
    And I fill in the name field with "A"
    And I click the "Save Changes" button
    Then I should see an error message
    And the name field should show a validation error

  Scenario: Fail to update with last name too short
    When I navigate to the profile edit page
    And I clear the last name field
    And I fill in the last name field with "B"
    And I click the "Save Changes" button
    Then I should see an error message
    And the last name field should show a validation error

  Scenario: Change user email
    When I navigate to the profile edit page
    And I fill in the new email field with "newemail@example.com"
    And I click the "Update Email" button
    Then I should see a message about verification email being sent

  Scenario: Cancel profile edit without saving
    When I navigate to the profile edit page
    And I clear the name field
    And I fill in the name field with "Should Not Save"
    And I click the "Cancel" button
    Then I should be redirected to the home page
    And my name should not be updated to "Should Not Save"

