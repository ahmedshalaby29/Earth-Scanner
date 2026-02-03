Feature: Delete Trip
  As an admin
  I want to delete a trip I created that hasn't taken place yet
  So I can remove incorrect or outdated entries

  Background:
    Given the app is running
    And I am logged in as an admin

  Scenario: Delete own future trip → success message, trip removed
    Given a trip exists from "Paris" to "London"
    When I navigate to the trip details page
    And I click the "Delete" button
    And I confirm the deletion
    Then I should see a success message "Trip deleted successfully"
    And I should be redirected to the trips page
    And the trip should no longer exist in the database
    And the trip should not be visible in the trip list

  Scenario: Attempt to delete other admin's trip → error shown
    Given another admin exists
    And a trip exists from "Paris" to "London" created by the other admin
    When I navigate to the trip details page for that trip
    Then I should not see a "Delete" button

  Scenario: Deleted trip no longer visible in list
    Given a trip exists from "Berlin" to "Munich"
    When I navigate to the trip details page
    And I click the "Delete" button
    And I confirm the deletion
    Then I should be redirected to the trips page
    And I should not see "Berlin" in the trip list
    And I should not see "Munich" in the trip list

  Scenario: Regular user cannot delete trips
    Given I am logged in as a user
    And a trip exists from "Paris" to "London"
    When I navigate to the trip details page
    Then I should not see a "Delete" button

