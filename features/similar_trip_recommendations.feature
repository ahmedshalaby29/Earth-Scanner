Feature: Show Recommended Trips When Viewing a Trip
  As a user
  When I open a trip details page
  I want to see up to 5 recommended similar trips
  So that I can easily explore other relevant travel options

  Scenario: Display up to 5 recommended trips
    Given I register as a new regular user
    And an admin has created 6 similar trips
    When I view the first trip details
    Then I should see exactly 5 recommended trips

  Scenario: Fewer available trips shows all available
    Given I register as a new regular user
    And an admin has created 3 similar trips
    When I view the first trip details
    Then I should see exactly 2 recommended trips

  Scenario: Current trip not included in recommendations
    Given I register as a new regular user
    And an admin has created a trip from "Paris" to "London" with price 100
    And an admin has created a trip from "Paris" to "Berlin" with price 110
    When I view the trip from "Paris" to "London"
    Then I should see "Paris" and "Berlin" in recommendations
    And I should not see "Paris" and "London" in recommendations

  Scenario: Similar trips are shown based on source and destination
    Given I register as a new regular user
    And an admin has created a trip from "Paris" to "London" with price 100
    And an admin has created a trip from "Paris" to "London" with price 120
    And an admin has created a trip from "Tokyo" to "Osaka" with price 100
    When I view the trip from "Paris" to "London" with price 100
    Then I should see the Paris to London trip with price 120 in recommendations
    And the Paris to London trip should rank higher than Tokyo to Osaka

  Scenario: No past trips for regular users in recommendations
    Given I register as a new regular user
    And an admin has created a future trip from "Paris" to "London" with price 100
    And an admin has created a past trip from "Paris" to "Berlin" with price 110
    And an admin has created a future trip from "Paris" to "Rome" with price 105
    When I view the future trip from "Paris" to "London"
    Then I should see "Rome" in recommendations
    And I should not see "Berlin" in recommendations

  Scenario: Admin can see past trips in recommendations
    Given I register as a new admin user
    And I create a future trip from "Paris" to "London" with price 100
    And I create a past trip from "Paris" to "Berlin" with price 110
    When I view the future trip from "Paris" to "London"
    Then I should see "Berlin" in recommendations

  Scenario: System works when only one other trip exists
    Given I register as a new regular user
    And an admin has created a trip from "Paris" to "London" with price 100
    And an admin has created a trip from "Paris" to "Berlin" with price 110
    When I view the trip from "Paris" to "London"
    Then I should see exactly 1 recommended trip
    And no errors should occur

  Scenario: Similarity calculation uses price proximity
    Given I register as a new regular user
    And an admin has created a trip from "Paris" to "London" with price 100
    And an admin has created a trip from "Paris" to "Rome" with price 105
    And an admin has created a trip from "Paris" to "Berlin" with price 500
    When I view the trip from "Paris" to "London" with price 100
    Then the Rome trip should appear before the Berlin trip in recommendations
