# AC-FR08.1: Trip Details
Feature: View Trip Details
  As a user
  I want to view the details of a trip
  So that I can see all relevant information before deciding to purchase

  Background:
    Given I am logged in as a user
    And a trip exists from "Paris" to "London"

  # AC-FR08.1-01: User can click on trip and view details
  Scenario: View trip details from list
    When I navigate to trips page
    And I click on the trip from "Paris" to "London"
    Then I should see the trip details page
    And I should see "Paris" as source city
    And I should see "London" as destination city
    And I should see the departure date
    And I should see the arrival date
    And I should see the price
    And I should see the CO2 emissions
    And I should see the transportation mean
    And I should see the available seats

  # AC-FR08.1-02: Trip detail view is read-only for regular users
  Scenario: Regular user cannot edit trip
    When I navigate to trips page
    And I click on the trip from "Paris" to "London"
    Then I should see the trip details page
    And I should not see an "Edit" button

  # AC-FR08.1-03: Admin can see edit button
  Scenario: Admin can access edit page
    Given I am logged in as an admin
    And a trip exists from "Berlin" to "Munich"
    When I navigate to trips page
    And I click on the trip from "Berlin" to "Munich"
    Then I should see the trip details page
    And I should see an "Edit" button

  # AC-FR08.1-04: Non-existent trip shows error
  Scenario: View non-existent trip
    When I navigate to trip details page with invalid ID
    Then I should see an error page

  # AC-FR08.1-05: Trip shows main picture
  Scenario: View trip with main picture
    Given a trip exists from "Tokyo" to "Osaka" with a main picture
    When I navigate to trips page
    And I click on the trip from "Tokyo" to "Osaka"
    Then I should see the main picture

  # AC-FR08.1-06: Trip shows multiple pictures in carousel
  Scenario: View trip with multiple pictures
    Given a trip exists from "Rome" to "Venice" with 3 pictures
    When I navigate to trips page
    And I click on the trip from "Rome" to "Venice"
    Then I should see a carousel with 3 pictures
    And I should see carousel navigation buttons

  # AC-FR08.1-07: Trip shows all information correctly
  Scenario: All trip information is displayed
    Given a trip exists with all details:
      | source_city      | Madrid     |
      | destination_city | Barcelona  |
      | departure_date   | tomorrow   |
      | arrival_date     | +2 days    |
      | price            | 89.99      |
      | co2_degree       | 45.5       |
      | transport        | train      |
      | available        | 60         |
      | sold             | 10         |
    When I navigate to trips page
    And I click on the trip from "Madrid" to "Barcelona"
    Then I should see "€89.99" as price
    And I should see "45.5 kg" as CO2 emissions
    And I should see "train" as transportation
    And I should see "50 / 60" as available tickets
    And I should see "1 day" as duration

  # AC-FR08.1-08: Can navigate back to home page
  Scenario: Navigate back to home from details
    When I navigate to trips page
    And I click on the trip from "Paris" to "London"
    Then I should see the trip details page
    When I click "Back to Home"
    Then I should be on the home page
