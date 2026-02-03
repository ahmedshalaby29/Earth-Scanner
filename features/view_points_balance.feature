Feature: View Points Balance
  As a user
  I want to view my loyalty points balance in my profile
  So that I can track my rewards and know how many points I have available

  Background:
    Given the application is running

  Scenario: User with zero points views their balance
    Given I register as a new user with email "john@example.com"
    And I am logged in as "john@example.com"
    And I have 0 loyalty points
    When I navigate to the profile edit page
    Then I should see my loyalty points balance as "0"
    And I should see a loyalty system description

  Scenario: User with points views their balance
    Given I register as a new user with email "jane@example.com"
    And I am logged in as "jane@example.com"
    And I have 50 loyalty points
    When I navigate to the profile edit page
    Then I should see my loyalty points balance as "50"
    And I should see a loyalty system description

  Scenario: User with many points views their balance
    Given I register as a new user with email "bob@example.com"
    And I am logged in as "bob@example.com"
    And I have 150 loyalty points
    When I navigate to the profile edit page
    Then I should see my loyalty points balance as "150"
    And I should see a loyalty system description

  Scenario: Points balance updates automatically after earning points
    Given I register as a new user with email "earner@example.com"
    And I am logged in as "earner@example.com"
    And I have 0 loyalty points
    And a future trip exists
    When I navigate to the profile edit page
    Then I should see my loyalty points balance as "0"
    When I purchase a ticket for the trip
    And I navigate to the profile edit page
    Then I should see my loyalty points balance as "1"

  Scenario: Points balance updates automatically after redeeming points
    Given I register as a new user with email "redeemer@example.com"
    And I am logged in as "redeemer@example.com"
    And I have 50 loyalty points
    And a future trip exists
    When I navigate to the profile edit page
    Then I should see my loyalty points balance as "50"
    When I purchase a ticket for the trip redeeming 10 points
    And I navigate to the profile edit page
    Then I should see my loyalty points balance as "41"

  Scenario: Points balance updates automatically after returning a ticket
    Given I register as a new user with email "returner@example.com"
    And I am logged in as "returner@example.com"
    And I have 0 loyalty points
    And a future trip exists
    When I purchase a ticket for the trip
    And I navigate to the profile edit page
    Then I should see my loyalty points balance as "1"
    When I return my ticket for the trip
    And I navigate to the profile edit page
    Then I should see my loyalty points balance as "0"

  Scenario: Loyalty system description is visible to all users
    Given I register as a new user with email "description@example.com"
    And I am logged in as "description@example.com"
    And I have 0 loyalty points
    When I navigate to the profile edit page
    Then I should see a loyalty system description
    And the loyalty system description should contain "Earn 1 point for every ticket purchased"

  Scenario: Points balance is prominently displayed
    Given I register as a new user with email "prominent@example.com"
    And I am logged in as "prominent@example.com"
    And I have 50 loyalty points
    When I navigate to the profile edit page
    Then I should see my loyalty points balance as "50"
    And the points balance should be easily visible
    And the points balance should show the word "points"
