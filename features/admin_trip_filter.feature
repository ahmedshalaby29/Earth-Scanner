Feature: Admin Trip Filter
  As an admin
  I want to view a list of future trips I have created on the main page
  So that I can easily manage and track trips that are scheduled to take place in the future

  Scenario: Admin filters to see only their own future trips
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Paris       | London           | +2 days        | admin1@test.com |
      | Berlin      | Rome             | +5 days        | admin1@test.com |
      | Madrid      | Barcelona        | +10 days       | admin1@test.com |
      | Tokyo       | Osaka            | +7 days        | admin2@test.com |
      | New York    | Boston           | -2 days        | admin1@test.com |
    When I navigate to the trips page
    Then I should see 5 trips displayed
    When I click the "My Upcoming" button
    Then I should see 3 trips displayed
    And I should see a trip from "Paris" to "London"
    And I should see a trip from "Berlin" to "Rome"
    And I should see a trip from "Madrid" to "Barcelona"
    And I should not see a trip from "Tokyo" to "Osaka"
    And I should not see a trip from "New York" to "Boston"

  Scenario: Admin can toggle between all trips and filtered trips
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Paris       | London           | +5 days        | admin1@test.com |
      | Berlin      | Rome             | +10 days       | admin2@test.com |
    When I navigate to the trips page
    Then I should see 2 trips displayed
    When I click the "My Upcoming" button
    Then I should see 1 trip displayed
    And I should see a trip from "Paris" to "London"
    When I click the "All Trips" button
    Then I should see 2 trips displayed

  Scenario: Non-admin users do not see the filter button
    Given I am logged in as "user@test.com" with password "User123"
    When I navigate to the trips page
    Then I should not see a "My Upcoming" button

  Scenario: Admin with no qualifying trips sees appropriate message
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Paris       | London           | -2 days        | admin1@test.com |
      | Berlin      | Rome             | +5 days        | admin2@test.com |
    When I navigate to the trips page
    And I click the "My Upcoming" button
    Then I should see "No upcoming trips found"

  Scenario: Clicking on a filtered trip shows trip details
    Given I am logged in as "admin1@test.com" with password "Admin123"
    And the following trips exist:
      | source_city | destination_city | departure_date | creator         |
      | Paris       | London           | +5 days        | admin1@test.com |
    When I navigate to the trips page
    And I click the "My Upcoming" button
    And I click on the trip from "Paris" to "London"
    Then I should see the trip detail page
    And I should see "Paris" as the source city
    And I should see "London" as the destination city
