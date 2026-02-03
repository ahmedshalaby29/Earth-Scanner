Feature: Manage trip editing
  As an admin
  I want to update my upcoming trips
  So that travelers always see accurate information

  Background:
    Given the app is running
    And I am logged in as an admin

  Scenario: Admin updates their own upcoming trip successfully
    Given a trip exists from "Paris" to "London"
    When I navigate to the trip edit page
    And I update the trip form with:
      | Field             | Value   |
      | Source City       | Berlin  |
      | Destination City  | Munich  |
      | Price             | 200.00  |
      | CO2 Emissions     | 75.5    |
      | Transportation    | train   |
      | Available Tickets | 60      |
    And I click the "Save Changes" button
    Then I should see a success message "Trip updated successfully"
    And the trip should have source city "Berlin"
    And the trip should have destination city "Munich"
    And the trip should have price "200.00"
    And the trip should have CO2 emissions "75.5"
    And the trip should have transportation mean "train"
    And the trip should have available tickets "60"

  Scenario: Admin cannot edit a trip created by another admin
    Given another admin exists
    And a trip exists from "Paris" to "London" created by the other admin
    When I navigate to the trip edit page for that trip
    Then I should see an error message "Trip not found or you don't have permission to edit it."

  Scenario: Regular user cannot access the edit page
    Given I am logged in as a user
    And a trip exists from "Paris" to "London"
    When I try to navigate to the trip edit page for that trip
    Then I should see an error message about unauthorized access

