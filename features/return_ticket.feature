Feature: Return Ticket
  As a regular user
  I want to return my purchased ticket before the trip date
  So that I can get my seat refunded and available again

  Background:
    Given I am a regular user

  Scenario: Return ticket 1 day before trip → refund issued
    Given I have purchased a ticket for a trip departing in 1 day
    When I visit the trip details page
    Then I should see a "Return Ticket" button
    When I click the "Return Ticket" button
    Then I should see a success message with refund confirmation
    And the available tickets should increase by 1
    And I should not see a "Return Ticket" button

  Scenario: Cannot return ticket on departure date
    Given I have purchased a ticket for a trip departing today
    When I visit the trip details page
    Then I should not see a "Return Ticket" button

  Scenario: Cannot return ticket after departure date
    Given I have purchased a ticket for a past trip
    When I visit the trip details page
    Then I should not see a "Return Ticket" button

  Scenario: Seat reopens to availability after return
    Given there is a trip with 10 available tickets
    And I have purchased a ticket for the trip departing in 1 day
    When I visit the trip details page
    Then I should see "9 / 10" available seats
    When I click the "Return Ticket" button
    Then I should see "10 / 10" available seats

