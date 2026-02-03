Feature: Loyalty Points & Rewards (FR-33)
  As a regular user
  I want to earn points for each booking and see my points balance
  So that I'm motivated to book more frequently

  Background:
    Given the application is running

  Scenario: User earns 1 point after confirmed booking
    Given I register as a new user with email "loyaluser@test.com"
    And I am logged in as "loyaluser@test.com"
    And I have 0 loyalty points
    And a future trip exists
    When I purchase a ticket for the trip
    Then I should see "Payment successful"
    And I should have 1 loyalty point
    And the points should be visible immediately

  Scenario: User earns points from multiple bookings
    Given I register as a new user with email "frequent@test.com"
    And I am logged in as "frequent@test.com"
    And I have 0 loyalty points
    And three different future trips exist
    When I purchase tickets for all three trips
    Then I should have 3 loyalty points

  Scenario: Points are not awarded for cancelled bookings
    Given I register as a new user with email "canceler@test.com"
    And I am logged in as "canceler@test.com"
    And I have 0 loyalty points
    And a future trip exists
    When I purchase a ticket for the trip
    Then I should have 1 loyalty point
    When I return the ticket
    Then I should have 0 loyalty points

  Scenario: Points persist across sessions
    Given I register as a new user with email "persistent@test.com"
    And I am logged in as "persistent@test.com"
    And a future trip exists
    When I purchase a ticket for the trip
    Then I should have 1 loyalty point
    When I log out
    And I log in as "persistent@test.com"
    Then I should still have 1 loyalty point

  Scenario: No duplicate points for the same booking
    Given I register as a new user with email "nodupe@test.com"
    And I am logged in as "nodupe@test.com"
    And I have 0 loyalty points
    And a future trip exists
    When I purchase a ticket for the trip
    Then I should have 1 loyalty point
    And my points should remain at 1 after page refresh

  Scenario: Points accumulate correctly
    Given I register as a new user with email "accumulator@test.com"
    And I am logged in as "accumulator@test.com"
    And I already have 5 loyalty points
    And a future trip exists
    When I purchase a ticket for the trip
    Then I should have 6 loyalty points

  Scenario: New user starts with 0 points
    Given I register as a new user with email "newbie@test.com"
    And I am logged in as "newbie@test.com"
    Then I should have 0 loyalty points
