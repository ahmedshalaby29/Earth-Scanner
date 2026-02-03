Feature: Admin Trip Access Isolation (FR-26)
  As an admin
  I want to only see and manage the trips I created
  So that I don't interfere with other admins' data

  Background:
    Given I am logged in as an admin

  # Core Acceptance Criteria: Admin A cannot view Admin B's trips
  Scenario: Admin cannot view another admin's trip details
    Given another admin has created a trip from "Tokyo" to "Osaka"
    When I try to navigate to that trip's details page
    Then I should be redirected to "/trips"
    And I should see an error message "You are not authorized to view this trip"

  Scenario: Admin cannot edit another admin's trip
    Given another admin has created a trip from "Tokyo" to "Osaka"
    When I try to navigate to that trip's edit page
    Then I should be redirected to "/trips"
    And I should see an error message "You are not authorized to edit this trip"

  Scenario: Admin can view their own trip details
    Given I have created a trip from "Paris" to "London"
    When I navigate to my trip's details page
    Then I should see "Paris → London"
    And I should see "Edit" button
    And I should see "Delete" button

  Scenario: Admin can edit their own trip
    Given I have created a trip from "Paris" to "London"
    When I navigate to my trip's edit page
    Then I should see "Edit Trip"
    And I should see the trip form with current data

  # My Trips Dashboard Isolation
  Scenario: Admin sees only their own trips in My Trips dashboard
    Given I have created a trip from "Paris" to "London"
    And I have created a trip from "Berlin" to "Vienna"
    And another admin has created a trip from "Tokyo" to "Osaka"
    And another admin has created a trip from "Seoul" to "Busan"
    When I navigate to "/trips/my-trips"
    Then I should see "Paris → London"
    And I should see "Berlin → Vienna"
    And I should not see "Tokyo → Osaka"
    And I should not see "Seoul → Busan"

  # Browse All Trips - Admins see only their own trips (FR-26 requirement)
  Scenario: Admin sees only their own trips in index page
    Given I have created a trip from "Paris" to "London"
    And another admin has created a trip from "Tokyo" to "Osaka"
    When I navigate to "/trips"
    Then I should see "Paris → London"
    And I should not see "Tokyo → Osaka"

  # But cannot manage other admin's trips from index
  Scenario: Admin does not see edit button for other admin's trips in index
    Given another admin has created a trip from "Tokyo" to "Osaka"
    When I navigate to "/trips"
    Then I should not see an "Edit" button for that trip

  Scenario: Admin can filter to see only their upcoming trips in index
    Given I have created a trip from "Paris" to "London"
    And another admin has created a trip from "Tokyo" to "Osaka"
    When I navigate to "/trips"
    And I toggle filter to "upcoming"
    Then I should see "Paris → London"
    And I should not see "Tokyo → Osaka"

  # Database query isolation
  Scenario: list_trips_by_admin returns only admin's trips
    Given I have created 2 trips
    And another admin has created 3 trips
    When the system calls list_trips_by_admin with my ID
    Then it should return exactly 2 trips
    And all trips should have my admin_id

  Scenario: get_admin_trip! fails for other admin's trip
    Given another admin has created a trip from "Tokyo" to "Osaka"
    When the system calls get_admin_trip! with that trip's ID and my admin ID
    Then it should raise Ecto.NoResultsError

  # Past trips isolation
  Scenario: Admin sees only their past trips
    Given I have created a past trip from "Madrid" to "Barcelona"
    And another admin has created a past trip from "Tokyo" to "Osaka"
    When I navigate to "/trips/past"
    Then I should see "Madrid → Barcelona"
    And I should not see "Tokyo → Osaka"
