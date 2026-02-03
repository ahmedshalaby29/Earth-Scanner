# AC-FR08: Trip Management - Create New Trip
Feature: Create Trip
  As an admin
  I want to create new trip offers with all relevant details
  So that users can browse and purchase them

  Background:
    Given I am logged in as an admin

  # AC-FR08-01: Valid trip creates successfully
  Scenario: Create trip with all required fields
    When I navigate to the create trip page
    And I select "plane" as transportation mean
    And I fill in the source city with "New York"
    And I fill in the destination city with "London"
    And I set departure date to tomorrow
    And I set arrival date to 2 days from now
    And I fill in the price with "299.99"
    And I fill in the CO2 emissions with "150.5"
    And I fill in the available tickets with "120"
    And I submit the trip form
    Then I should see "Trip created successfully"
    And the trip should exist in the database

  # AC-FR08-02: Missing required field shows validation error
  Scenario: Create trip without source city
    When I navigate to the create trip page
    And I select "bus" as transportation mean
    And I fill in the destination city with "Paris"
    And I set departure date to tomorrow
    And I set arrival date to 2 days from now
    And I fill in the price with "49.99"
    And I fill in the CO2 emissions with "30.0"
    And I fill in the available tickets with "50"
    And I submit the trip form
    Then I should see an error for "Source city"

  # AC-FR08-02: Missing CO2 field
  Scenario: Create trip without CO2 emissions
    When I navigate to the create trip page
    And I select "plane" as transportation mean
    And I fill in the source city with "Madrid"
    And I fill in the destination city with "Barcelona"
    And I set departure date to tomorrow
    And I set arrival date to 2 days from now
    And I fill in the price with "59.99"
    And I fill in the available tickets with "40"
    And I submit the trip form
    Then I should see an error for "CO2 degree"

  # AC-FR08-02: Price must be positive
  Scenario: Create trip with zero price
    When I navigate to the create trip page
    And I select "train" as transportation mean
    And I fill in the source city with "Berlin"
    And I fill in the destination city with "Munich"
    And I set departure date to tomorrow
    And I set arrival date to 2 days from now
    And I fill in the price with "0"
    And I fill in the CO2 emissions with "25.5"
    And I fill in the available tickets with "60"
    And I submit the trip form
    Then I should see an error for "Price"

  # AC-FR08-02: CO2 cannot be negative
  Scenario: Create trip with negative CO2
    When I navigate to the create trip page
    And I select "plane" as transportation mean
    And I fill in the source city with "Tokyo"
    And I fill in the destination city with "Seoul"
    And I set departure date to tomorrow
    And I set arrival date to 2 days from now
    And I fill in the price with "199.99"
    And I fill in the CO2 emissions with "-10"
    And I fill in the available tickets with "80"
    And I submit the trip form
    Then I should see an error for "CO2 degree"

  # AC-FR08-02: Arrival date must be on or after departure
  Scenario: Create trip with arrival before departure
    When I navigate to the create trip page
    And I select "plane" as transportation mean
    And I fill in the source city with "Tokyo"
    And I fill in the destination city with "Seoul"
    And I set departure date to 2 days from now
    And I set arrival date to tomorrow
    And I fill in the price with "199.99"
    And I fill in the CO2 emissions with "120.0"
    And I fill in the available tickets with "80"
    And I submit the trip form
    Then I should see an error for "Arrival date"

  # AC-FR08-02: Departure date cannot be in the past
  Scenario: Create trip with past departure date
    When I navigate to the create trip page
    And I select "bus" as transportation mean
    And I fill in the source city with "Amsterdam"
    And I fill in the destination city with "Brussels"
    And I set departure date to yesterday
    And I set arrival date to tomorrow
    And I fill in the price with "29.99"
    And I fill in the CO2 emissions with "15.0"
    And I fill in the available tickets with "35"
    And I submit the trip form
    Then I should see an error for "Departure date"

  # AC-FR08-01: Trip appears in trip list
  Scenario: Created trip appears in trips list
    When I navigate to the create trip page
    And I select "bus" as transportation mean
    And I fill in the source city with "Amsterdam"
    And I fill in the destination city with "Brussels"
    And I set departure date to tomorrow
    And I set arrival date to 2 days from now
    And I fill in the price with "29.99"
    And I fill in the CO2 emissions with "15.0"
    And I fill in the available tickets with "35"
    And I submit the trip form
    Then I should see "Trip created successfully"
    When I navigate to trips page
    Then I should see a trip from "Amsterdam" to "Brussels"

  # AC-FR08-01: Duration is auto-calculated
  Scenario: Trip duration is calculated automatically
    When I navigate to the create trip page
    And I select "train" as transportation mean
    And I fill in the source city with "Rome"
    And I fill in the destination city with "Venice"
    And I set departure date to tomorrow
    And I set arrival date to 3 days from now
    And I fill in the price with "39.99"
    And I fill in the CO2 emissions with "20.0"
    And I fill in the available tickets with "70"
    And I submit the trip form
    Then I should see "Trip created successfully"
    And the trip duration should be 2 days
