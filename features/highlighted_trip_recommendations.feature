Feature: Highlighted trip recommendations
  As a traveler
  I want to quickly spot the top trips
  So that I can decide between the best price, speed, and sustainability options

  Background:
    Given the app is running
    And a user exists with email "jane@example.com" and password "Secret123"
    And I am logged in as "jane@example.com" with password "Secret123"

  Scenario: Top 3 highlighted trips appear above the results
    Given the following highlight trips exist:
      | Source | Destination | Price | Duration | CO2 | Mode |
      | Paris  | Rome        | 49.00 | 5        | 90  | plane |
      | Madrid | Lisbon      | 120.00| 1        | 110 | train |
      | Berlin | Prague      | 135.00| 3        | 25  | bus   |
    When I navigate to trips page
    Then I should see highlighted trip recommendations

  Scenario: Each highlighted card shows the correct trip
    Given the following highlight trips exist:
      | Source | Destination | Price | Duration | CO2 | Mode |
      | Paris  | Rome        | 49.00 | 5        | 90  | plane |
      | Madrid | Lisbon      | 120.00| 1        | 110 | train |
      | Berlin | Prague      | 135.00| 3        | 25  | bus   |
    When I navigate to trips page
    Then the cheapest recommendation card should show "Paris" to "Rome" with price "49.00"
    And the fastest recommendation card should show "Madrid" to "Lisbon" with duration "1"
    And the greenest recommendation card should show "Berlin" to "Prague" with CO2 "25"

