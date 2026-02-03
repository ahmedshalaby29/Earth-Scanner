# User Story: Search for trips by source and destination cities
Feature: Search Trips
  As a regular user
  I want to search for trips by source and destination cities
  So that I can find options that match my travel plans

  Background:
    Given I am logged in as a user
    And a trip exists from "Paris" to "London"
    And a trip exists from "Paris" to "Berlin"
    And a trip exists from "Madrid" to "Barcelona"
    And a trip exists from "Berlin" to "Prague"

  # Search by source city
  Scenario: Search trips by source city
    When I navigate to trips page
    And I fill in the source city search field with "Paris"
    And I submit the search form
    Then I should see trips from "Paris" to "London"
    And I should see trips from "Paris" to "Berlin"
    And I should not see trips from "Madrid"
    And I should not see trips from "Berlin"

  # Search by destination city
  Scenario: Search trips by destination city
    When I navigate to trips page
    And I fill in the destination city search field with "London"
    And I submit the search form
    Then I should see trips from "Paris" to "London"
    And I should not see trips to "Berlin"
    And I should not see trips to "Barcelona"
    And I should not see trips to "Prague"

  # Search by both source and destination cities
  Scenario: Search trips by both source and destination cities
    When I navigate to trips page
    And I fill in the source city search field with "Paris"
    And I fill in the destination city search field with "London"
    And I submit the search form
    Then I should see trips from "Paris" to "London"
    And I should not see trips from "Paris" to "Berlin"
    And I should not see trips from "Madrid" to "Barcelona"

  # Search with no results
  Scenario: Search returns no results when no trips match
    When I navigate to trips page
    And I fill in the source city search field with "Tokyo"
    And I fill in the destination city search field with "Seoul"
    And I submit the search form
    Then I should see "No trips found matching your search"
    And I should see a link to clear the search

  # Case-insensitive search
  Scenario: Search is case-insensitive
    When I navigate to trips page
    And I fill in the source city search field with "paris"
    And I fill in the destination city search field with "LONDON"
    And I submit the search form
    Then I should see trips from "Paris" to "London"

  # Partial match search
  Scenario: Search matches partial city names
    When I navigate to trips page
    And I fill in the source city search field with "Par"
    And I fill in the destination city search field with "Lon"
    And I submit the search form
    Then I should see trips from "Paris" to "London"

  # Clear search
  Scenario: Clear search and show all trips
    When I navigate to trips page
    And I fill in the source city search field with "Paris"
    And I submit the search form
    Then I should see a clear search button
    When I click the clear search button
    Then I should see all trips
    And I should see trips from "Paris" to "London"
    And I should see trips from "Madrid" to "Barcelona"
    And I should see trips from "Berlin" to "Prague"

  # Search with empty fields shows all trips
  Scenario: Search with empty fields shows all trips
    When I navigate to trips page
    And I submit the search form with empty fields
    Then I should see all trips
    And I should see trips from "Paris" to "London"
    And I should see trips from "Madrid" to "Barcelona"
    And I should see trips from "Berlin" to "Prague"

  # Search form is visible on trips page
  Scenario: Search form is displayed on trips page
    When I navigate to trips page
    Then I should see the search form
    And I should see the source city input field
    And I should see the destination city input field
    And I should see the search submit button

  # Filter by price
  Scenario: Filter trips by minimum price
    Given a trip exists from "Paris" to "London" with price "50.00"
    And a trip exists from "Madrid" to "Barcelona" with price "200.00"
    When I navigate to trips page
    And I set minimum price filter to "100.00"
    And I submit the search form
    Then I should see trips with price at least "100.00"
    And I should not see trips with price less than "100.00"

  Scenario: Filter trips by maximum price
    Given a trip exists from "Paris" to "London" with price "50.00"
    And a trip exists from "Madrid" to "Barcelona" with price "200.00"
    When I navigate to trips page
    And I set maximum price filter to "100.00"
    And I submit the search form
    Then I should see trips with price at most "100.00"
    And I should not see trips with price more than "100.00"

  Scenario: Filter trips by price range
    Given a trip exists from "Paris" to "London" with price "50.00"
    And a trip exists from "Madrid" to "Barcelona" with price "150.00"
    And a trip exists from "Berlin" to "Prague" with price "300.00"
    When I navigate to trips page
    And I set minimum price filter to "100.00"
    And I set maximum price filter to "200.00"
    And I submit the search form
    Then I should see trips from "Madrid" to "Barcelona"
    And I should not see trips from "Paris" to "London"
    And I should not see trips from "Berlin" to "Prague"

  # Filter by duration
  Scenario: Filter trips by minimum duration
    Given a trip exists from "Paris" to "London" with duration 2 days
    And a trip exists from "Madrid" to "Barcelona" with duration 5 days
    When I navigate to trips page
    And I set minimum duration filter to "4"
    And I submit the search form
    Then I should see trips with duration at least 4 days
    And I should not see trips with duration less than 4 days

  Scenario: Filter trips by maximum duration
    Given a trip exists from "Paris" to "London" with duration 2 days
    And a trip exists from "Madrid" to "Barcelona" with duration 5 days
    When I navigate to trips page
    And I set maximum duration filter to "3"
    And I submit the search form
    Then I should see trips with duration at most 3 days
    And I should not see trips with duration more than 3 days

  # Filter by CO2
  Scenario: Filter trips by minimum CO2
    Given a trip exists from "Paris" to "London" with CO2 "30.0"
    And a trip exists from "Madrid" to "Barcelona" with CO2 "100.0"
    When I navigate to trips page
    And I set minimum CO2 filter to "50.0"
    And I submit the search form
    Then I should see trips with CO2 at least "50.0"
    And I should not see trips with CO2 less than "50.0"

  Scenario: Filter trips by maximum CO2
    Given a trip exists from "Paris" to "London" with CO2 "30.0"
    And a trip exists from "Madrid" to "Barcelona" with CO2 "100.0"
    When I navigate to trips page
    And I set maximum CO2 filter to "50.0"
    And I submit the search form
    Then I should see trips with CO2 at most "50.0"
    And I should not see trips with CO2 more than "50.0"

  # Filter by departure date
  Scenario: Filter trips by minimum departure date
    Given a trip exists from "Paris" to "London" departing in 5 days
    And a trip exists from "Madrid" to "Barcelona" departing in 15 days
    When I navigate to trips page
    And I set minimum departure date filter to 10 days from now
    And I submit the search form
    Then I should see trips departing on or after the minimum date
    And I should not see trips departing before the minimum date

  Scenario: Filter trips by maximum departure date
    Given a trip exists from "Paris" to "London" departing in 5 days
    And a trip exists from "Madrid" to "Barcelona" departing in 15 days
    When I navigate to trips page
    And I set maximum departure date filter to 10 days from now
    And I submit the search form
    Then I should see trips departing on or before the maximum date
    And I should not see trips departing after the maximum date

  # Filter by arrival date
  Scenario: Filter trips by minimum arrival date
    Given a trip exists from "Paris" to "London" arriving in 8 days
    And a trip exists from "Madrid" to "Barcelona" arriving in 20 days
    When I navigate to trips page
    And I set minimum arrival date filter to 15 days from now
    And I submit the search form
    Then I should see trips arriving on or after the minimum date
    And I should not see trips arriving before the minimum date

  Scenario: Filter trips by maximum arrival date
    Given a trip exists from "Paris" to "London" arriving in 8 days
    And a trip exists from "Madrid" to "Barcelona" arriving in 20 days
    When I navigate to trips page
    And I set maximum arrival date filter to 15 days from now
    And I submit the search form
    Then I should see trips arriving on or before the maximum date
    And I should not see trips arriving after the maximum date

  # Combined filters
  Scenario: Combine city search with price filter
    Given a trip exists from "Paris" to "London" with price "50.00"
    And a trip exists from "Paris" to "Berlin" with price "200.00"
    When I navigate to trips page
    And I fill in the source city search field with "Paris"
    And I set minimum price filter to "100.00"
    And I submit the search form
    Then I should see trips from "Paris" to "Berlin"
    And I should not see trips from "Paris" to "London"

  Scenario: Combine multiple filters
    Given a trip exists from "Paris" to "London" with price "150.00", duration 3 days, and CO2 "75.0"
    And a trip exists from "Madrid" to "Barcelona" with price "200.00", duration 5 days, and CO2 "100.0"
    When I navigate to trips page
    And I set minimum price filter to "140.00"
    And I set maximum price filter to "160.00"
    And I set minimum duration filter to "2"
    And I set maximum duration filter to "4"
    And I set minimum CO2 filter to "70.0"
    And I set maximum CO2 filter to "80.0"
    And I submit the search form
    Then I should see trips from "Paris" to "London"
    And I should not see trips from "Madrid" to "Barcelona"

