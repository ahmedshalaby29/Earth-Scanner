Feature: Admin Past Trips View
  As an admin
  I want to view a list of past trips I created
  So that I can track my previous offers

  Scenario: Admin views their own past trips on dedicated page
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Paris       | London           | -5 days        | admin1@test.com |
      | Berlin      | Rome             | -10 days       | admin1@test.com |
      | Madrid      | Barcelona        | +5 days        | admin1@test.com |
      | Tokyo       | Osaka            | -7 days        | admin2@test.com |
      | New York    | Boston           | today          | admin1@test.com |
    When I navigate to "/trips/past"
    Then I should see 2 trips displayed
    And I should see a trip from "Paris" to "London"
    And I should see a trip from "Berlin" to "Rome"
    And I should not see a trip from "Madrid" to "Barcelona"
    And I should not see a trip from "Tokyo" to "Osaka"
    And I should not see a trip from "New York" to "Boston"

  Scenario: Past trips page has link to all trips
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Paris       | London           | -5 days        | admin1@test.com |
      | Berlin      | Rome             | +10 days       | admin2@test.com |
    When I navigate to "/trips/past"
    Then I should see 1 trip displayed
    And I should see a trip from "Paris" to "London"
    And I should see a "Back to All Trips" button

  Scenario: Non-admin users cannot access past trips page
    Given I am logged in as "user@test.com" with password "User123"
    When I navigate to "/trips/past"
    Then I should be redirected to "/trips"

  Scenario: Admin with no past trips sees appropriate message
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Paris       | London           | +5 days        | admin1@test.com |
      | Berlin      | Rome             | +10 days       | admin2@test.com |
    When I navigate to "/trips/past"
    Then I should see "No past trips found"

  Scenario: Past trips are sorted by departure date descending (most recent first)
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Tokyo       | Osaka            | -10 days       | admin1@test.com |
      | Paris       | London           | -2 days        | admin1@test.com |
      | Madrid      | Barcelona        | -5 days        | admin1@test.com |
    When I navigate to "/trips/past"
    Then I should see 3 trips displayed
    And "Paris" should appear before "Madrid" in the trip list
    And "Madrid" should appear before "Tokyo" in the trip list

  Scenario: Clicking on a past trip shows trip details
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Paris       | London           | -5 days        | admin1@test.com |
    When I navigate to "/trips/past"
    And I click on the trip from "Paris" to "London"
    Then I should see the trip detail page
    And I should see "Paris" as the source city
    And I should see "London" as the destination city
