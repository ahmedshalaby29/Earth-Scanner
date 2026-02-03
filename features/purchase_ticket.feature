Feature: Purchase Ticket
  As a regular user
  I want to purchase tickets for trips
  So that I can secure my spot on a journey

  Background:
    Given I am a regular user

  Scenario: Successfully purchase a ticket for a future trip
    Given there is a trip with 10 available tickets
    When I visit the trip details page
    Then I should see a "Purchase Ticket" button
    When I click the "Purchase Ticket" button
    Then I should see a success message with booking reference
    And the available tickets should decrease by 1

  Scenario: Cannot see purchase button on past trips
    Given there is a past trip
    When I visit the trip details page
    Then I should not see a "Purchase Ticket" button

  Scenario: Cannot see purchase button on sold out trips
    Given there is a sold out trip
    When I visit the trip details page
    Then I should not see a "Purchase Ticket" button
    And I should see a "Sold Out" badge

  Scenario: Available tickets update after purchase
    Given there is a trip with 5 available tickets
    When I visit the trip details page
    Then I should see "5 / 5" available seats
    When I click the "Purchase Ticket" button
    Then I should see "4 / 5" available seats

  Scenario: Purchase button disappears when last ticket is bought
    Given there is a trip with 1 available ticket
    When I visit the trip details page
    And I click the "Purchase Ticket" button
    Then I should not see a "Purchase Ticket" button
    And I should see a "Sold Out" badge

  Scenario: Admin users cannot purchase tickets
    Given I am an admin user
    And there is a trip that I created with 10 available tickets
    When I visit the trip details page
    Then I should not see a "Purchase Ticket" button
    And I should see an "Edit" button

  Scenario: Multiple users can purchase tickets independently
    Given there is a trip with 10 available tickets
    And another regular user exists
    When I purchase a ticket for the trip
    And the other user purchases a ticket for the trip
    Then the trip should have 8 available tickets
