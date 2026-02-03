# 🀀 EarthScanner — Software Requirements Specification (SRS)
**Version:** 1.0  
**Date:** November 2025  
**Project:** EarthScanner Trip Management System  
**Prepared by:** Team 13  

---

## 1. Introduction
The **EarthScanner** system enables admins to manage eco-friendly travel offerings and users to search, book, and manage trips securely.  
It emphasizes sustainable travel, secure authentication, and intuitive navigation.

---

## 2. Scope
The system provides:

- Secure registration and authentication for admins and users.  
- Admin management of trips (creation, modification, deletion).  
- User search, booking, and refund of trips.  
- Loyalty point system (extra feature).

---

## 3. Functional Requirements (FR)

### **EPIC 1 — User Management**
| ID | Requirement |
|----|--------------|
| **FR-01** | **User Registration:** Users can register with username, password, name, last name, email, birthdate, nationality, residence address, and phone number. |
| **FR-02** | **Admin Registration:** Admins can be created with username, password, email, and phone number. |
| **FR-03** | **Login & Logout:** Users (both types) can securely log in/out using email and password. |
| **FR-04** | **Change Password:** Users can update their password after verifying their old one. |
| **FR-05** | **Delete Account:** Users can delete their account and all associated data permanently. |
| **FR-06** | **Edit Profile:** Users can modify personal details (editable fields differ by role). |
| **FR-07** | **Password Security:** Passwords must be hashed (bcrypt or Argon2). |

---

### **EPIC 2 — Trip Management (Admin)**
| ID | Requirement |
|----|--------------|
| **FR-08** | **Create Trip:** Admin can create new trips with all required data: source, destination, transport mode, times, price, number of seats, image, and trip dates. |
| **FR-09** | **Compute Duration Automatically:** Trip duration auto-calculated from departure and arrival times. |
| **FR-10** | **Recommended Price Calculation:** System suggests average price from similar trips (by transport and duration). |
| **FR-11** | **View Past Trips:** Admin can view past (completed) trips. |
| **FR-12** | **Manage Future Trips:** Admin can view, edit, or delete upcoming trips they created. |
| **FR-13** | **Trip Picture Management:** Trip creation supports uploading one representative image. |

---

### **EPIC 3 — Trip Search & Purchase (User)**
| ID | Requirement |
|----|--------------|
| **FR-14** | **Search Trips:** Authenticated users can search trips by source and destination (past trips excluded). |
| **FR-15** | **Filter Results:** Users can filter by price, duration, departure, and arrival times. |
| **FR-16** | **Sort Results:** Users can sort by price or duration. |
| **FR-17** | **Highlighted Trips Section:** System displays fastest and cheapest trips above search results. |
| **FR-18** | **Purchase Ticket:** Users can purchase available trip tickets, decreasing remaining seat count. |
| **FR-19** | **Return Ticket:** Users can refund purchased tickets before departure, restoring seat availability. |
| **FR-20** | **Highlight Purchased & Sold-Out Trips:** Purchased trips marked as green; sold-out as gray (non-purchasable). |
| **FR-21** | **View Trip Details:** Clicking a trip shows complete trip info on a detail page. |
| **FR-22** | **Similar Trip Recommendations:** System shows up to 5 similar trips based on source, destination, and price similarity. |
| **FR-23** | **Search History:** Stores and displays last 5 user searches for quick re-access. |

---

### **EPIC 4 — Access Control & Security**
| ID | Requirement |
|----|--------------|
| **FR-24** | **Role-Based Access Control:** Admins and users see only pages relevant to their role. |
| **FR-25** | **Unauthorized Access Restriction:** Non-logged users can access only login and homepage. |
| **FR-26** | **Admin Trip Isolation:** Admins can only view and modify trips they created. |
| **FR-27** | **User Data Privacy:** Users cannot access or view other users’ information. |

---

### **EPIC 5 — Navigation & General UI**
| ID | Requirement |
|----|--------------|
| **FR-28** | **Home Page Access Links:** Home page always shows login/logout and account details links. |
| **FR-29** | **Persistent Search Bar:** Logged-in regular users can always access search bar. |
| **FR-30** | **Quick Admin Access:** Admin dashboard accessible within one click (“My Trips”). |
| **FR-31** | **Quick User Access:** Users can access past/future purchased trips within one click (“My Trips”). |

---

### **EPIC 6 — Loyalty & Reward Points (Extra Feature)**
| ID | Requirement |
|----|--------------|
| **FR-34** | **Earn Points:** Users earn points for each booking. |
| **FR-35** | **Redeem Points:** Users can redeem accumulated points when booking. |
| **FR-36** | **View Points Balance:** Users can view and track loyalty balance from their profile. |

---

## 4. Non-Functional Requirements (NFR)
| ID | Requirement |
|----|--------------|
| **NFR-01** | **Security:** Passwords must be hashed (bcrypt/Argon2), and all communications use HTTPS. |
| **NFR-02** | **Authentication:** Sessions expire after inactivity; JWT or secure cookies used. |
| **NFR-03** | **Performance:** Search results return in ≤ 3 seconds for 10k trips. |
| **NFR-04** | **Scalability:** System supports 10,000 concurrent users. |
| **NFR-05** | **Availability:** System uptime ≥ 99%. |
| **NFR-06** | **Usability:** Interface consistent across roles, responsive (mobile & desktop). |
| **NFR-07** | **Maintainability:** Code modular and documented; CI/CD pipelines automated. |
| **NFR-08** | **Data Integrity:** Transactions (purchase/refund) ensure atomic seat count updates. |
| **NFR-09** | **Privacy:** Complies with GDPR for user data storage and deletion. |
| **NFR-10** | **Audit Logging:** All admin operations (trip creation/deletion) logged with timestamp. |

