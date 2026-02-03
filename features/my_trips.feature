Feature: My Trips
  As a regular user
  I want to view my past and upcoming purchased trips from a single location
  So that I can easily manage my bookings

  Background:
    Given I am logged in as a regular user

  Scenario: View My Trips page
    When I click "My Trips"
    Then I should see the "My Trips" page
    And I should see "Upcoming Trips" section
    And I should see "Past Trips" section

  Scenario: View empty state when no trips purchased
    When I click "My Trips"
    Then I should see "You don't have any upcoming trips"
    And I should see "You don't have any past trips"

  Scenario: View upcoming purchased trips
    Given I have purchased a ticket for an upcoming trip from "Paris" to "London"
    When I click "My Trips"
    Then I should see "Paris → London" in the upcoming trips section
    And I should see the booking reference for that trip

  Scenario: View past purchased trips
    Given I have purchased a ticket for a past trip from "Berlin" to "Vienna"
    When I click "My Trips"
    Then I should see "Berlin → Vienna" in the past trips section
    And I should see the booking reference for that trip

  Scenario: View both past and upcoming trips
    Given I have purchased a ticket for an upcoming trip from "Rome" to "Milan"
    And I have purchased a ticket for a past trip from "Madrid" to "Barcelona"
    When I click "My Trips"
    Then I should see "Rome → Milan" in the upcoming trips section
    And I should see "Madrid → Barcelona" in the past trips section

  Scenario: View trip details on My Trips page
    Given I have purchased a ticket for an upcoming trip from "Paris" to "London"
    When I click "My Trips"
    Then I should see the departure date for that trip
    And I should see the arrival date for that trip
    And I should see the price for that trip
    And I should see a "View Details" link for that trip

