# User Story: Sort trips by price, CO₂, and duration
Feature: Sort Trips
  As a regular user
  I want to sort trips by price, CO₂ pollution degree, and duration
  So that I can easily find the most relevant ones

  Background:
    Given I am logged in as a user
    And a trip exists from "Paris" to "London" with price "100.00", CO2 "50.0", and duration 3 days
    And a trip exists from "Madrid" to "Barcelona" with price "200.00", CO2 "100.0", and duration 5 days
    And a trip exists from "Berlin" to "Prague" with price "150.00", CO2 "75.0", and duration 2 days

  # Sort by price
  Scenario: Sort trips by price ascending
    When I navigate to trips page
    And I click the sort by price button
    Then trips should be sorted by price in ascending order
    And the first trip should have the lowest price

  Scenario: Sort trips by price descending
    When I navigate to trips page
    And I click the sort by price button
    And I click the sort by price button again
    Then trips should be sorted by price in descending order
    And the first trip should have the highest price

  # Sort by CO2
  Scenario: Sort trips by CO2 ascending
    When I navigate to trips page
    And I click the sort by CO2 button
    Then trips should be sorted by CO2 in ascending order
    And the first trip should have the lowest CO2

  Scenario: Sort trips by CO2 descending
    When I navigate to trips page
    And I click the sort by CO2 button
    And I click the sort by CO2 button again
    Then trips should be sorted by CO2 in descending order
    And the first trip should have the highest CO2

  # Sort by duration
  Scenario: Sort trips by duration ascending
    When I navigate to trips page
    And I click the sort by duration button
    Then trips should be sorted by duration in ascending order
    And the first trip should have the shortest duration

  Scenario: Sort trips by duration descending
    When I navigate to trips page
    And I click the sort by duration button
    And I click the sort by duration button again
    Then trips should be sorted by duration in descending order
    And the first trip should have the longest duration

  # Combine sorting with search
  Scenario: Sort filtered trips by price
    When I navigate to trips page
    And I fill in the source city search field with "Paris"
    And I submit the search form
    And I click the sort by price button
    Then I should see trips from "Paris" to "London"
    And trips should be sorted by price

  # Combine sorting with filters
  Scenario: Sort filtered trips by CO2
    When I navigate to trips page
    And I set minimum price filter to "120.00"
    And I submit the search form
    And I click the sort by CO2 button
    Then trips should be sorted by CO2
    And all trips should have price at least "120.00"

  # Sort buttons are visible
  Scenario: Sort buttons are displayed
    When I navigate to trips page
    Then I should see the sort by price button
    And I should see the sort by CO2 button
    And I should see the sort by duration button

  # Active sort indicator
  Scenario: Active sort shows indicator
    When I navigate to trips page
    And I click the sort by price button
    Then the sort by price button should be highlighted
    And I should see a sort direction indicator


