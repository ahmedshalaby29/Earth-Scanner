Feature: Admin My Trips Dashboard
  As a logged-in admin
  I want to access my list of created trips with one click
  So that I can quickly manage my offers

  Background:
    Given I am logged in as an admin

  Scenario: Click "My Trips" → dashboard opens
    When I click "My Trips"
    Then I should see the admin dashboard
    And I should see "Upcoming Trips" section
    And I should see "Past Trips" section

  Scenario: View empty state when admin has no trips
    When I click "My Trips"
    Then I should see "Manage your created trips and offers"
    And I should see empty state for upcoming trips
    And I should see empty state for past trips

  Scenario: View created trips on admin dashboard
    Given I have created an upcoming trip from "Paris" to "London"
    When I click "My Trips"
    Then I should see "Paris → London" in the upcoming trips section
    And I should see the trip details including available tickets

  Scenario: View past created trips on admin dashboard
    Given I have created a past trip from "Berlin" to "Vienna"
    When I click "My Trips"
    Then I should see "Berlin → Vienna" in the past trips section

  Scenario: View both past and upcoming created trips
    Given I have created an upcoming trip from "Rome" to "Milan"
    And I have created a past trip from "Madrid" to "Barcelona"
    When I click "My Trips"
    Then I should see "Rome → Milan" in the upcoming trips section
    And I should see "Madrid → Barcelona" in the past trips section

  Scenario: Admin sees only their own created trips
    Given I have created an upcoming trip from "Paris" to "London"
    And another admin has created an upcoming trip from "Tokyo" to "Osaka"
    When I click "My Trips"
    Then I should see "Paris → London" in the upcoming trips section
    And I should not see "Tokyo → Osaka" in the upcoming trips section

  Scenario: Admin sees Edit button for their trips
    Given I have created an upcoming trip from "Paris" to "London"
    When I click "My Trips"
    Then I should see an "Edit" button for that trip
    And I should see a "View Details" link for that trip

