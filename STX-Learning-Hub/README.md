# Learning Platform Smart Contract

A Clarity smart contract that rewards users with STX tokens for time spent learning about the Stacks blockchain.

## Overview

This smart contract implements a learning platform where users can register, start learning sessions, complete lessons, and earn STX rewards based on their time commitment. The platform tracks user progress, manages lessons, and distributes rewards proportionally to time spent learning.

## Core Features

- User registration and profile management
- Learning session tracking with start/end functionality
- Lesson creation and management system
- Automatic reward calculation based on session duration
- Lesson completion tracking
- Administrative controls for platform management
- Session duration limits and validation
- Platform pause/resume capability

## Architecture

### Data Structures

**Users Map**
- `registered-at`: Block height of registration
- `total-time-spent`: Cumulative learning time in seconds
- `total-rewards-earned`: Total STX rewards accumulated
- `lessons-completed`: Number of completed lessons
- `last-session-end`: Block height of last session end
- `active-session`: Boolean indicating active session status

**Learning Sessions Map**
- `start-time`: Session start block height
- `end-time`: Session end block height
- `duration`: Session duration in blocks
- `reward-amount`: STX reward earned
- `lesson-id`: Associated lesson identifier

**Lessons Map**
- `title`: Lesson title (max 100 characters)
- `description`: Lesson description (max 500 characters)
- `estimated-duration`: Expected duration in seconds
- `reward-multiplier`: Multiplier applied to base reward (1-1000)
- `active`: Boolean indicating lesson availability
- `created-at`: Block height of lesson creation

**Lesson Completions Map**
- `completed-at`: Block height of completion
- `time-spent`: Time invested in lesson
- `reward-earned`: Reward received for completion

**Active Sessions Map**
- `session-id`: Current session identifier
- `lesson-id`: Associated lesson
- `start-time`: Session start block height

### Configuration Variables

**Reward Parameters**
- `reward-rate`: Base reward rate in micro-STX per hour (default: 10)
- `max-session-duration`: Maximum allowed session duration in seconds (default: 14400 / 4 hours)
- `min-session-duration`: Minimum required session duration in seconds (default: 60 / 1 minute)

**Platform Statistics**
- `total-users`: Number of registered users
- `total-lessons`: Number of created lessons
- `total-rewards-distributed`: Cumulative rewards distributed
- `platform-paused`: Platform operational status

### Validation Constants

- `MAX-REWARD-MULTIPLIER`: 1000
- `MAX-ESTIMATED-DURATION`: 86400 seconds (24 hours)
- `MAX-REWARD-RATE`: 1000000 micro-STX per hour
- `MAX-SESSION-DURATION-LIMIT`: 86400 seconds (24 hours)

## Public Functions

### User Functions

**register-user**
```clarity
(register-user)
```
Registers a new user on the platform. Users must register before starting sessions.

Returns: `(ok true)`

Errors:
- `ERR-ALREADY-REGISTERED`: User is already registered

**start-session**
```clarity
(start-session (lesson-id uint))
```
Initiates a new learning session for a specific lesson.

Parameters:
- `lesson-id`: ID of the lesson to study

Returns: `(ok session-id)`

Errors:
- `ERR-NOT-REGISTERED`: User not registered
- `ERR-LESSON-NOT-FOUND`: Invalid or inactive lesson
- `ERR-SESSION-ACTIVE`: User already has an active session
- `ERR-NOT-AUTHORIZED`: Platform is paused

**end-session**
```clarity
(end-session)
```
Ends the current learning session and calculates rewards based on duration.

Returns: `(ok reward-amount)`

Errors:
- `ERR-NOT-REGISTERED`: User not registered
- `ERR-INVALID-SESSION`: No active session found
- `ERR-INVALID-TIME`: Session duration below minimum
- `ERR-SESSION-TOO-LONG`: Session duration exceeds maximum
- `ERR-NOT-AUTHORIZED`: Platform is paused

**complete-lesson**
```clarity
(complete-lesson (lesson-id uint))
```
Marks a lesson as completed for the user.

Parameters:
- `lesson-id`: ID of the lesson to mark complete

Returns: `(ok true)`

Errors:
- `ERR-NOT-REGISTERED`: User not registered
- `ERR-LESSON-NOT-FOUND`: Lesson does not exist
- `ERR-INVALID-SESSION`: Lesson does not match active session
- `ERR-ALREADY-COMPLETED`: Lesson already completed by user

**claim-rewards**
```clarity
(claim-rewards)
```
Claims accumulated rewards for the user.

Returns: `(ok rewards)`

Errors:
- `ERR-NOT-REGISTERED`: User not registered
- `ERR-INSUFFICIENT-REWARDS`: No rewards available to claim

**fund-contract**
```clarity
(fund-contract (amount uint))
```
Allows anyone to fund the contract with STX for reward distribution.

Parameters:
- `amount`: Amount of STX to transfer to contract

Returns: `(ok true)`

### Administrative Functions

**create-lesson**
```clarity
(create-lesson (title (string-ascii 100)) (description (string-ascii 500)) 
               (estimated-duration uint) (reward-multiplier uint))
```
Creates a new lesson on the platform.

Parameters:
- `title`: Lesson title (non-empty, max 100 chars)
- `description`: Lesson description (non-empty, max 500 chars)
- `estimated-duration`: Expected duration in seconds (1 to 86400)
- `reward-multiplier`: Reward multiplier percentage (1 to 1000)

Returns: `(ok lesson-id)`

Errors:
- `ERR-NOT-AUTHORIZED`: Caller is not contract owner
- `ERR-EMPTY-STRING`: Title or description is empty
- `ERR-INVALID-DURATION`: Duration out of valid range
- `ERR-INVALID-MULTIPLIER`: Multiplier out of valid range
- `ERR-LESSON-ALREADY-EXISTS`: Lesson ID already exists

**update-reward-rate**
```clarity
(update-reward-rate (new-rate uint))
```
Updates the base reward rate for the platform.

Parameters:
- `new-rate`: New reward rate in micro-STX per hour (1 to 1000000)

Returns: `(ok true)`

Errors:
- `ERR-NOT-AUTHORIZED`: Caller is not contract owner
- `ERR-INVALID-RATE`: Rate out of valid range

**update-session-limits**
```clarity
(update-session-limits (min-duration uint) (max-duration uint))
```
Updates minimum and maximum session duration limits.

Parameters:
- `min-duration`: Minimum session duration in seconds (must be > 0)
- `max-duration`: Maximum session duration in seconds (must be > min-duration and <= 86400)

Returns: `(ok true)`

Errors:
- `ERR-NOT-AUTHORIZED`: Caller is not contract owner
- `ERR-INVALID-DURATION`: Duration constraints violated

**toggle-lesson-status**
```clarity
(toggle-lesson-status (lesson-id uint))
```
Toggles the active status of a lesson.

Parameters:
- `lesson-id`: ID of the lesson to toggle

Returns: `(ok true)`

Errors:
- `ERR-NOT-AUTHORIZED`: Caller is not contract owner
- `ERR-LESSON-NOT-FOUND`: Lesson does not exist
- `ERR-INVALID-INPUT`: Invalid lesson ID

**toggle-platform-pause**
```clarity
(toggle-platform-pause)
```
Pauses or resumes platform operations.

Returns: `(ok paused-status)`

Errors:
- `ERR-NOT-AUTHORIZED`: Caller is not contract owner

## Read-Only Functions

**get-user-stats**
```clarity
(get-user-stats (user principal))
```
Retrieves complete statistics for a user.

**get-lesson**
```clarity
(get-lesson (lesson-id uint))
```
Retrieves lesson details.

**get-session**
```clarity
(get-session (user principal) (session-id uint))
```
Retrieves specific session details.

**get-lesson-completion**
```clarity
(get-lesson-completion (user principal) (lesson-id uint))
```
Retrieves lesson completion details for a user.

**get-active-session**
```clarity
(get-active-session (user principal))
```
Retrieves active session information for a user.

**get-reward-rate**
```clarity
(get-reward-rate)
```
Returns current reward rate.

**get-total-users**
```clarity
(get-total-users)
```
Returns total registered users.

**get-total-lessons**
```clarity
(get-total-lessons)
```
Returns total created lessons.

**get-total-rewards-distributed**
```clarity
(get-total-rewards-distributed)
```
Returns cumulative rewards distributed.

**is-platform-paused**
```clarity
(is-platform-paused)
```
Returns platform pause status.

**get-session-limits**
```clarity
(get-session-limits)
```
Returns minimum and maximum session duration limits.

**get-contract-balance**
```clarity
(get-contract-balance)
```
Returns current STX balance of contract.

**is-user-registered**
```clarity
(is-user-registered (user principal))
```
Checks if a user is registered.

**has-active-session**
```clarity
(has-active-session (user principal))
```
Checks if a user has an active session.

**get-user-session-count**
```clarity
(get-user-session-count (user principal))
```
Returns total number of sessions for a user.

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Unauthorized access attempt |
| u101 | ERR-ALREADY-REGISTERED | User already registered |
| u102 | ERR-NOT-REGISTERED | User not registered |
| u103 | ERR-INVALID-SESSION | Invalid or missing session |
| u104 | ERR-SESSION-TOO-LONG | Session exceeds maximum duration |
| u105 | ERR-INSUFFICIENT-REWARDS | No rewards available |
| u106 | ERR-LESSON-NOT-FOUND | Lesson does not exist |
| u107 | ERR-LESSON-ALREADY-EXISTS | Lesson ID already in use |
| u108 | ERR-ALREADY-COMPLETED | Lesson already completed |
| u109 | ERR-INVALID-TIME | Invalid session duration |
| u110 | ERR-SESSION-ACTIVE | Active session already exists |
| u111 | ERR-INVALID-INPUT | Invalid input parameter |
| u112 | ERR-INVALID-DURATION | Duration out of valid range |
| u113 | ERR-INVALID-MULTIPLIER | Multiplier out of valid range |
| u114 | ERR-INVALID-RATE | Rate out of valid range |
| u115 | ERR-EMPTY-STRING | String parameter is empty |

## Reward Calculation

Rewards are calculated using the formula:

```
base_reward = (duration * reward_rate) / 3600
final_reward = (base_reward * lesson_multiplier) / 100
```

Where:
- `duration`: Session duration in seconds
- `reward_rate`: Platform reward rate in micro-STX per hour
- `lesson_multiplier`: Lesson-specific multiplier (1-1000)