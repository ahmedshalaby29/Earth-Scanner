# User Story FR-23: Search History (Last 5 Searches)
Feature: Search History
  As a regular user
  I want the system to store my last 5 searches
  So that I can quickly revisit recent trip results

  Background:
    Given I am logged in as a regular user
    And a trip exists from "Paris" to "London"
    And a trip exists from "Berlin" to "Munich"
    And a trip exists from "Madrid" to "Barcelona"
    And a trip exists from "Rome" to "Milan"
    And a trip exists from "Amsterdam" to "Rotterdam"
    And a trip exists from "Vienna" to "Salzburg"

  # Basic search history saving
  Scenario: System saves search history when user performs a search
    When I navigate to the trips page
    And I search for trips from "Paris" to "London"
    Then the search should be saved in my history
    And I should see the search in recent searches section

  # Display last 5 searches
  Scenario: System displays last 5 searches for user
    When I navigate to the trips page
    And I search for trips from "Paris" to "London"
    And I search for trips from "Berlin" to "Munich"
    And I search for trips from "Madrid" to "Barcelona"
    And I search for trips from "Rome" to "Milan"
    And I search for trips from "Amsterdam" to "Rotterdam"
    Then I should see 5 searches in recent searches section
    And I should see "Paris" to "London" in recent searches
    And I should see "Berlin" to "Munich" in recent searches
    And I should see "Madrid" to "Barcelona" in recent searches
    And I should see "Rome" to "Milan" in recent searches
    And I should see "Amsterdam" to "Rotterdam" in recent searches

  # 6th search removes first search
  Scenario: Performing 6th search removes the oldest search
    When I navigate to the trips page
    And I search for trips from "Paris" to "London"
    And I search for trips from "Berlin" to "Munich"
    And I search for trips from "Madrid" to "Barcelona"
    And I search for trips from "Rome" to "Milan"
    And I search for trips from "Amsterdam" to "Rotterdam"
    Then I should see 5 searches in recent searches section
    And I should see "Paris" to "London" in recent searches
    When I search for trips from "Vienna" to "Salzburg"
    Then I should see 5 searches in recent searches section
    And I should not see "Paris" to "London" in recent searches
    And I should see "Vienna" to "Salzburg" in recent searches
    And I should see "Berlin" to "Munich" in recent searches
    And I should see "Madrid" to "Barcelona" in recent searches
    And I should see "Rome" to "Milan" in recent searches
    And I should see "Amsterdam" to "Rotterdam" in recent searches

  # Restore search from history
  Scenario: User can restore a previous search from history
    When I navigate to the trips page
    And I search for trips from "Paris" to "London"
    And I search for trips from "Berlin" to "Munich"
    And I clear the search form
    Then I should not see search results for "Paris"
    When I click on "Paris" to "London" in recent searches
    Then I should see the search form filled with "Paris" to "London"
    And I should see trips from "Paris" to "London"

  # Recent searches shows most recent first
  Scenario: Recent searches are displayed in reverse chronological order
    When I navigate to the trips page
    And I search for trips from "Paris" to "London"
    And I wait for 1 second
    And I search for trips from "Berlin" to "Munich"
    And I wait for 1 second
    And I search for trips from "Madrid" to "Barcelona"
    Then the first recent search should be "Madrid" to "Barcelona"
    And the second recent search should be "Berlin" to "Munich"
    And the third recent search should be "Paris" to "London"

  # Search history with filters
  Scenario: System saves search with filters
    When I navigate to the trips page
    And I search for trips from "Paris" to "London" with minimum price "100"
    Then the search should be saved with filters in my history
    When I click on the search in recent searches
    Then I should see the search form filled with "Paris" to "London"
    And I should see the minimum price filter set to "100"

  # Empty search fields not saved
  Scenario: Empty searches are not saved to history
    When I navigate to the trips page
    And I submit empty search form
    Then no search should be saved to history
    And I should not see any recent searches

  # Search history persists across sessions
  Scenario: Search history is available after logout and login
    When I navigate to the trips page
    And I search for trips from "Paris" to "London"
    And I search for trips from "Berlin" to "Munich"
    And I should see 2 searches in recent searches section
    When I logout
    And I login again
    And I navigate to the trips page
    Then I should see 2 searches in recent searches section
    And I should see "Paris" to "London" in recent searches
    And I should see "Berlin" to "Munich" in recent searches

  # Different users have separate search histories
  Scenario: Different users maintain separate search histories
    When I navigate to the trips page
    And I search for trips from "Paris" to "London"
    And I should see "Paris" to "London" in recent searches
    When I logout
    And another user logs in
    And navigates to the trips page
    Then they should not see any recent searches
    When they search for trips from "Berlin" to "Munich"
    Then they should see "Berlin" to "Munich" in recent searches
    But they should not see "Paris" to "London" in recent searches
