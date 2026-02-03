Feature: Restrict Past Trips Visibility
  As a system
  I want to restrict past trips visibility based on user role
  So that regular users only see available trips

  Scenario: Regular user registers and cannot see past trips in search
    Given I register as a new regular user
    And an admin has created a past trip
    And an admin has created a future trip
    When I navigate to the trips page
    Then I should see the future trip
    And I should not see the past trip

  Scenario: Regular user cannot access past trips page
    Given I register as a new regular user
    When I try to access the past trips page
    Then I should be redirected to the trips page
    And I should see an error message about authorization

  Scenario: Admin registers and can see past trips in their filter
    Given I register as a new admin user
    And I create a past trip
    And I create a future trip
    When I navigate to the trips page
    And I click on the My Past filter button
    Then I should see the past trip
    And I should not see the future trip

  Scenario: Admin can access past trips page
    Given I register as a new admin user
    And I create a past trip
    When I navigate to the past trips page
    Then I should see the past trip
    And I should see "My Past Trips"

  Scenario: Regular user search excludes past trips
    Given I register as a new regular user
    And an admin has created a past trip with source "Paris" and destination "OldLondon"
    And an admin has created a future trip with source "Paris" and destination "Berlin"
    When I navigate to the trips page
    And I search for trips from "Paris"
    Then I should see "Berlin"
    And I should not see "OldLondon"

  Scenario: Past trips remain in database
    Given I register as a new admin user
    And I create a past trip with source "Rome" and destination "Venice"
    When I navigate to the past trips page
    Then I should see "Rome"
    And I should see "Venice"

  Scenario: Trips departing today are not considered past
    Given I register as a new regular user
    And an admin has created a trip departing today
    When I navigate to the trips page
    Then I should see the trip departing today
