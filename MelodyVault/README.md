# MelodyVault 🎵

A decentralized music album production platform where musicians create albums and listeners fund them through blockchain-based stakes with track-by-track milestone releases.

## Overview

MelodyVault empowers independent musicians to raise production funds directly from their listeners. Albums are divided into tracks, with funds released as each track is completed and approved by the audio engineer.

## Key Features

- **Album Proposals**: Musicians submit album concepts with artist bios
- **Listener-Backed Funding**: Fans stake STX to support albums
- **Track-Based Milestones**: Funds released per completed track
- **Listener Consensus**: 55% upvote rate required for album funding
- **Transparent Production**: All tracks and production notes on-chain

## Core Concepts

### Music Albums
Each album proposal includes:
- Album name and artist biography
- Total production fund
- Multiple tracks (1-5 per album)
- Listening session period (~7 days)

### Album Tracks
Individual songs in the album:
- Track-specific budgets
- Concept descriptions
- Production notes
- Status tracking (Recording → Mixing → Released)

### Listener Stakes
Fan funding mechanism:
- Minimum 200 STX stake
- Upvote or downvote album
- Voting power based on stake size

## Smart Contract Functions

### For Musicians

**propose-music-album**
```clarity
(propose-music-album 
    "Blockchain Blues" 
    "An indie artist exploring the intersection of technology and soul..." 
    u5000000 
    u5)
```

**design-album-track**
```clarity
(design-album-track album-id u0 u1000000 "Track 1: A melancholic exploration of...")
```

**submit-production-notes**
```clarity
(submit-production-notes album-id track-id "Recorded in Abbey Road, featuring...")
```

### For Listeners

**provide-listener-stake**
```clarity
(provide-listener-stake album-id true u500)
```

### For Audio Engineer (Admin)

**approve-track-completion**
```clarity
(approve-track-completion album-id track-id)
```

## Read-Only Functions

- `get-music-album` - Retrieve album details
- `get-album-track` - View track information
- `get-listener-stake` - Check stake status
- `get-album-verdict` - Determine funding status
- `get-album-counter` - Total albums proposed
- `get-listener-portfolio` - View listener's investment history

## Album Status Flow

```
LISTENING → (consensus reached) → FUNDED/DECLINED
   ↓
RECORDING → MIXING → RELEASED
   ↓
PLATINUM (all tracks released)
```

## Constants & Limits

- **Minimum Stake**: 200 STX
- **Listening Session**: 672 blocks (~7 days)
- **Funding Threshold**: 55%
- **Max Production Fund**: 600,000,000 microSTX
- **Track Limit**: 1-5 per album
- **Min Album Name**: 8 characters
- **Min Bio**: 20 characters

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u400 | ERR_ENGINEER_ONLY | Action restricted to audio engineer |
| u401 | ERR_INVALID_ALBUM | Album ID doesn't exist |
| u402 | ERR_DUPLICATE_STAKE | Already staked on this album |
| u403 | ERR_INSUFFICIENT_STAKE | Below minimum stake amount |
| u404 | ERR_SESSION_CLOSED | Listening session ended |
