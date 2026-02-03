Feature: User Registration

  As a new user or admin
  I want to register an account by providing my personal details
  So that I can access EarthScanner's features according to my role

  Background:
    Given the app is running

  Scenario: Register regular user with valid credentials
    Given I open the registration page
    And I select the User role
    When I fill in the registration form with:
      | Field           | Value               |
      | Username        | johndoe             |
      | Password        | SecurePass123       |
      | Confirm Password| SecurePass123       |
      | Name            | John                |
      | Last Name       | Doe                 |
      | Email           | john@example.com    |
      | Birthdate       | 15-01-1990          |
      | Nationality     | American            |
      | Address         | 123 Main St         |
      | Phone           | +1234567890         |
    And I submit the registration form
    Then I should be redirected to the login page
    And I should see a success message
    And a user account should be created with email "john@example.com"

  Scenario: Register admin with valid admin code
    Given I open the registration page
    And I select the Admin role
    When I fill in the registration form with:
      | Field           | Value               |
      | Username        | adminuser           |
      | Password        | AdminPass123        |
      | Confirm Password| AdminPass123        |
      | Name            | Admin               |
      | Last Name       | User                |
      | Email           | admin@example.com   |
      | Birthdate       | 20-05-2000          |
      | Nationality     | Canadian            |
      | Address         | 456 Admin Ave       |
      | Phone           | +1987654321         |
    And I fill in "Admin Code" with "ADMIN_SECRET_CODE"
    And I submit the registration form
    Then I should be redirected to the login page
    And I should see a success message
    And an admin account should be created with email "admin@example.com"

  Scenario: Register user with existing email
    Given a user already exists with email "existing@example.com"
    And I am on the registration page
    And I select the User role
    When I fill in the registration form with:
      | Field           | Value               |
      | Username        | newuser             |
      | Password        | SecurePass123       |
      | Confirm Password| SecurePass123       |
      | Name            | New                 |
      | Last Name       | User                |
      | Email           | existing@example.com|
      | Birthdate       | 10-03-1995          |
      | Nationality     | British             |
      | Address         | 789 New St          |
      | Phone           | +1122334455         |
    And I submit the registration form
    Then I should see an error message about duplicate email
    And I should remain on the registration page

  Scenario: Register with invalid password
    Given I open the registration page
    And I select the User role
    When I fill in the registration form with:
      | Field           | Value               |
      | Username        | testuser            |
      | Password        | weak                |
      | Confirm Password| weak                |
      | Name            | Test                |
      | Last Name       | User                |
      | Email           | test@example.com    |
      | Birthdate       | 10-03-1995          |
      | Nationality     | French              |
      | Address         | 321 Test Rd         |
      | Phone           | +9988776655         |
    And I submit the registration form
    Then I should see a password validation error message
    And I should remain on the registration page

  Scenario: Register admin with invalid admin code
    Given I open the registration page
    And I select the Admin role
    When I fill in the registration form with:
      | Field           | Value               |
      | Username        | badadmin            |
      | Password        | AdminPass123        |
      | Confirm Password| AdminPass123        |
      | Name            | Bad                 |
      | Last Name       | Admin               |
      | Email           | badadmin@example.com|
      | Birthdate       | 10-03-1995          |
      | Nationality     | German              |
      | Address         | 654 Bad St          |
      | Phone           | +1122334455         |
    And I fill in "Admin Code" with "WRONG_CODE"
    And I submit the registration form
    Then I should see an error message about invalid admin code
    And I should remain on the registration page

  Scenario: Register with invalid email format
    Given I open the registration page
    And I select the User role
    When I fill in the registration form with:
      | Field           | Value               |
      | Username        | emailtest           |
      | Password        | SecurePass123       |
      | Confirm Password| SecurePass123       |
      | Name            | Email               |
      | Last Name       | Test                |
      | Email           | invalid-email       |
      | Birthdate       | 10-03-1995          |
      | Nationality     | Spanish             |
      | Address         | 147 Email Ave       |
      | Phone           | +5544332211         |
    And I submit the registration form
    Then I should see an email validation error message
    And I should remain on the registration page
