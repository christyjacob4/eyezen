# Librelook - Break Reminder & Wellness App

> A beautiful, intelligent macOS application that reduces eye strain, prevents digital fatigue, and promotes healthy work habits through smart break reminders.

## Installation

### Homebrew (Recommended)

```bash
brew install --cask christyjacob4/librelook/librelook
```

### Direct Download

Download the latest `Librelook.dmg` from [GitHub Releases](https://github.com/christyjacob4/librelook/releases/latest), open the DMG, and drag Librelook to your Applications folder.

> **Note:** Librelook is currently unsigned. On first launch, right-click the app and select "Open" to bypass Gatekeeper, or go to System Settings > Privacy & Security and click "Open Anyway".

## Vision

Build a native macOS break reminder application that seamlessly integrates into users' workflows without being intrusive. The app should feel like a thoughtful companion that genuinely cares about the user's wellbeing, not a nagging timer. Every interaction should be delightful, calming, and motivating.

## Core Philosophy

- **Non-Disruptive**: Intelligent enough to know when NOT to interrupt
- **Beautifully Minimal**: Clean, calming design that reduces stress rather than adding to it
- **Truly Smart**: Understands context - video calls, gaming, deep work, idle time
- **Highly Customizable**: Every user works differently; the app should adapt to them
- **Native Excellence**: Built with Swift, leveraging macOS capabilities fully

## Target User

Knowledge workers, developers, designers, writers, and anyone who spends extended hours at their computer and wants to maintain their health without sacrificing productivity.

---

## Feature Specifications

### 1. Core Break Management System

#### Break Timer Engine
- **Customizable intervals**: User-defined work periods (default: 20 minutes)
- **Customizable break durations**: User-defined rest periods (default: 20 seconds)
- **20-20-20 rule implementation**: Industry-standard eye health practice
- **Flexible scheduling**: Balance between frequent short breaks and longer work sessions

#### Break Controls
- **Delay options**:
  - +1 minute (quick extension)
  - +5 minutes (need to finish a thought)
  - +10 minutes (in the zone)
- **Skip functionality**: Ability to skip breaks when critical
- **Pause/Resume**: Manual control over the timer
- **Reset**: Start fresh when needed

#### Visual Break Screen
- **Full-screen overlay**: Immersive break experience (with transparency options)
- **Custom backgrounds**:
  - User's own images
  - Beautiful wallpaper collection (curated library)
  - Gradient options (calming color schemes)
  - Solid colors with opacity control
- **Countdown display**: Large, readable timer showing remaining break time
- **Motivational messages**:
  - Customizable text overlays
  - Rotation of wellness tips
  - Inspirational quotes
  - Custom user messages
- **Smooth animations**: Fade in/out, gentle transitions

### 2. Intelligent Auto-Pause System

The app should be smart enough to pause automatically during:

#### Video Calls
- Zoom meetings
- Google Meet
- Microsoft Teams
- FaceTime
- Slack calls
- Discord voice/video
- Any camera-using application

#### Screen Recording & Sharing
- QuickTime recording
- OBS Studio
- ScreenFlow
- Any active screen share session

#### Media Playback
- Full-screen video (YouTube, Netflix, etc.)
- QuickTime Player
- VLC and other media players
- Spotify (optional, if showing now playing)

#### Gaming
- Full-screen games
- Steam games
- Epic Games
- Any application in full-screen gaming mode

#### Focus Apps
- Deep work applications (Notion, writing apps)
- Code editors during active typing sessions
- Integration with macOS Focus Filters
- Custom user-defined applications

#### Idle Detection
- Pause timer when user is idle (no keyboard/mouse activity)
- Configurable idle threshold (default: 5 minutes)
- Resume when activity detected
- Smart detection to avoid false positives

### 3. Wellness Features

#### Posture Reminders
- Periodic notifications to check posture
- Customizable frequency (separate from break timer)
- Visual cues or sound alerts
- Track "good posture" streaks

#### Blink Rate Monitoring
- Gentle reminders to blink consciously
- Prevent dry eyes during intense focus
- Configurable frequency
- Optional blink counter/tracker

#### Pre-Break Notifications
- Advance warning before break (30s, 1min, 2min options)
- Allows finishing current thought/task
- Subtle notification style
- Countdown in menu bar

#### Hydration Reminders (Bonus)
- Remind users to drink water
- Separate timer from breaks
- Track daily water intake goal

### 4. Menu Bar Integration

#### Status Display
- Current timer state (working/breaking)
- Countdown timer display
- Pause/Active indicator
- Quick stats (breaks today, time saved)

#### Quick Actions Menu
- Start/Pause timer
- Skip current break
- Delay break
- Open preferences
- View statistics
- Quit application

#### Visual States
- Different icon styles for different states:
  - Active (timer running)
  - Paused (user or auto-pause)
  - Break time (in break)
  - Disabled

### 5. Customization & Preferences

#### Timing Settings
- Work interval duration (5-60 minutes)
- Break duration (10 seconds - 5 minutes)
- Longer break intervals (every 4th break = 5 min, etc.)
- Pre-break notification timing

#### Audio Settings
- Custom sounds for:
  - Break start
  - Break end
  - Pre-break notification
- Sound library (calm, minimal options)
- Volume control
- Option to disable all sounds

#### Visual Customization
- Break screen backgrounds (library + custom)
- Color schemes (light/dark mode + custom)
- Font choices for messages
- Animation speed/style preferences

#### Notification Preferences
- Notification style (banner, alert, silent)
- Sound preferences per notification type
- Do Not Disturb integration
- Focus mode compatibility

#### Auto-Pause Configuration
- Enable/disable per category
- Add custom applications to watch
- Set sensitivity levels
- Whitelist/blacklist apps

### 6. Automation & Integration

#### Global Keyboard Shortcuts
- Start/Pause timer (e.g., `Cmd+Shift+P`)
- Skip break (e.g., `Cmd+Shift+S`)
- Open preferences (e.g., `Cmd+Shift+,`)
- Delay break (e.g., `Cmd+Shift+D`)
- All shortcuts customizable

#### AppleScript Support
- Script-based timer control
- Query timer status
- Trigger breaks programmatically
- Integration with other automation tools

#### Shortcuts App Integration
- Pre-built shortcuts for common actions
- Trigger based on time of day
- Location-based triggers
- Integration with other apps

#### macOS Focus Filters
- Automatically pause during Do Not Disturb
- Integration with Focus modes (Work, Personal, Sleep)
- Custom rules per Focus mode

#### Multi-Monitor Support
- Break screen on all monitors or primary only
- Individual countdown displays per monitor
- Smart detection of active monitor
- Cursor-following countdown widget option

### 7. Analytics & Statistics

#### Personal Metrics
- Total breaks taken
- Total break time
- Longest work streak
- Average work interval
- Breaks skipped (track but don't shame)
- Week/month/year views

#### Wellness Insights
- Eye strain reduction estimates
- Productivity patterns
- Best break times identified
- Personalized recommendations

#### Streak Tracking
- Consecutive days using the app
- Break completion rate
- Perfect week/month achievements
- Motivational milestones

#### Data Visualization
- Beautiful charts and graphs
- Weekly/monthly summaries
- Export data (CSV/JSON)
- Privacy-first (all data local)

### 8. Advanced Features

#### Floating Countdown Widget
- Small, translucent timer that follows cursor
- Always visible without being intrusive
- Customizable position and style
- Hover-to-expand for controls

#### Smart Break Suggestions
- Machine learning-based break timing
- Adapt to user's natural rhythm
- Suggest breaks during low-activity periods
- Avoid interrupting flow states

#### Team Sync (Optional)
- Sync break times with team members
- Shared break rooms (video/chat)
- Team wellness challenges
- Respect individual schedules

#### Companion iOS App
- Mirror break reminders on iPhone/iPad
- Continue breaks away from desk
- Sync statistics across devices
- Apple Watch complications

#### Accessibility Features
- VoiceOver support
- High contrast mode
- Reduced motion options
- Keyboard-only navigation
- Adjustable text sizes

---

## Technical Architecture

### Technology Stack

#### Frontend
- **Swift + SwiftUI**: Modern, native macOS development
- **AppKit**: For menu bar and system-level integrations
- **Combine**: Reactive programming for state management

#### System Integration
- **Core Graphics**: Custom animations and visual effects
- **AVFoundation**: Audio playback
- **ApplicationServices**: Screen recording detection
- **IOKit**: Idle time detection
- **ScreenCaptureKit**: Screen recording/sharing detection (macOS 13+)

#### Data & Storage
- **Core Data**: Local statistics and user preferences
- **UserDefaults**: App settings
- **FileManager**: Custom background images
- **CloudKit** (optional): Cross-device sync

#### Automation
- **NSAppleScript**: AppleScript support
- **Shortcuts Framework**: Shortcuts app integration
- **Accessibility APIs**: Window and application monitoring

### System Requirements
- macOS 13.0 (Ventura) or later
- Apple Silicon (M1/M2/M3) + Intel support
- 50 MB disk space
- Accessibility permissions (for smart pause features)
- Screen recording permission (for detection features)

---

## Design System

### Visual Principles

1. **Calm & Minimal**: Every design decision should reduce stress, not add to it
2. **Native Excellence**: Feel like a first-party Apple application
3. **Delightful Details**: Micro-interactions that make users smile
4. **Accessibility First**: Beautiful AND usable by everyone

### Color Palette

#### Primary Colors
- **Wellness Green**: Calming, health-focused accent color
- **Focus Blue**: Professional, trustworthy
- **Warm Amber**: Gentle alert/warning color

#### Neutral System
- Adapt to macOS light/dark mode
- High contrast support
- Custom theme support

### Typography
- **SF Pro**: System font for consistency
- **SF Mono**: For timer displays (clear, readable)
- Adjustable sizes for accessibility
- Clear hierarchy

### Iconography
- SF Symbols throughout
- Custom menu bar icons for states
- Consistent style across all icons
- Support for symbol variants (fill/outline)

### Animation Principles
- **Gentle**: No jarring movements
- **Purposeful**: Every animation has meaning
- **Fast**: 60fps minimum, 120fps on ProMotion
- **Respectful**: Can be reduced or disabled

### Break Screen Design
- **Full-screen overlay** with customizable opacity
- **Beautiful backgrounds** (photo library included)
- **Large, clear countdown** (SF Rounded, bold)
- **Motivational message** (subtle, not preachy)
- **Quick actions** (delay/skip) - appear on hover
- **Progress indicator** (subtle circular or linear)
- **Smooth transitions** (fade in/out)

### Menu Bar Design
- **Minimal footprint**: Small, unobtrusive icon
- **Status at a glance**: Color/style indicates state
- **Quick access menu**: Fast, organized
- **Beautiful popover**: Alternative to menu for stats

---

## User Experience Flow

### First Launch Experience
1. Welcome screen with value proposition
2. Quick setup wizard:
   - Choose break intervals
   - Select notification style
   - Set up auto-pause preferences
   - Grant necessary permissions (explained clearly)
3. Optional: Take first guided break
4. Tutorial tooltips (dismissible, non-intrusive)

### Daily Usage Flow
1. App runs in background (menu bar only)
2. Pre-break notification appears
3. Break screen takes over (full-screen or overlay)
4. User can delay or skip if needed
5. Break completes → gentle sound + fade out
6. Back to work → timer restarts automatically

### Settings Experience
- Clean, organized preference panes
- Preview-as-you-edit for visual settings
- Validation for timing inputs
- Quick reset to defaults
- Import/export settings

---

## Distribution Strategy

### Launch Channels
1. **Direct Download**: From project website
2. **Homebrew**: `brew install --cask librelook`
3. **Mac App Store**: Reach broader audience
4. **Setapp**: Subscription service inclusion

### Marketing Site Requirements
- Beautiful landing page
- Clear value proposition
- Feature showcase with visuals
- Pricing information (if applicable)
- Documentation site
- Blog for wellness/productivity tips
- Press kit

### Monetization Options
1. **Free + Premium**: Core features free, advanced paid
2. **One-time purchase**: Fair price for lifetime access
3. **Subscription**: Ongoing updates and cloud features
4. **Open Source**: Community-driven with optional donations

---

## Development Priorities

### MVP (Phase 1)
- [x] Core timer functionality
- [x] Basic break screen with countdown
- [x] Menu bar integration
- [x] Delay/skip controls
- [x] Basic preferences (timing, sounds)
- [x] Dark mode support

### Phase 2
- [x] Smart auto-pause (video calls, screen recording)
- [x] Custom backgrounds
- [x] Pre-break notifications
- [x] Keyboard shortcuts
- [x] Statistics tracking

### Phase 3
- [ ] Floating countdown widget
- [ ] Posture & blink reminders
- [ ] AppleScript/Shortcuts integration
- [ ] Advanced auto-pause (gaming, focus apps)
- [ ] Multi-monitor support

### Phase 4
- [ ] iOS companion app
- [ ] Team features
- [ ] Cloud sync
- [ ] Machine learning-based timing
- [ ] Wellness insights

---

## Success Metrics

### User Engagement
- Daily active users
- Average breaks taken per day
- Break completion rate (not skipped)
- Retention rate (7-day, 30-day)

### Health Impact
- User-reported reduction in eye strain
- User-reported productivity improvements
- Average time away from screen per day

### Business Metrics (if applicable)
- Downloads
- Conversion rate (free to paid)
- Customer satisfaction score
- App Store rating
- Word-of-mouth growth

---

## Competitive Advantages

1. **Truly Smart**: Best-in-class auto-pause detection
2. **Beautiful by Default**: Design that users want to show off
3. **Native Performance**: Fast, lightweight, battery-efficient
4. **Privacy First**: All data stays on device
5. **Highly Customizable**: Works for every type of user
6. **Thoughtful UX**: Every detail considered

---

## Technical Considerations

### Performance
- Minimal CPU usage (<1% average)
- Low memory footprint (<50 MB)
- Battery efficient (no constant polling)
- Fast launch time (<1 second)

### Privacy
- No telemetry by default
- Optional anonymous analytics (opt-in)
- All user data stored locally
- No cloud requirements for core features
- Open source consideration for transparency

### Security
- Sandboxed when possible
- Minimal permissions required
- Regular security audits
- Prompt updates for vulnerabilities

### Accessibility
- Full VoiceOver support
- Keyboard navigation
- High contrast mode
- Reduced motion support
- Customizable text sizes

---

## Documentation Requirements

### User Documentation
- Getting started guide
- Feature documentation
- Troubleshooting guide
- FAQs
- Video tutorials

### Developer Documentation (if open source)
- Architecture overview
- Contributing guidelines
- Code style guide
- API documentation
- Build instructions

---

## Testing Strategy

### Unit Tests
- Timer logic
- Auto-pause detection
- Preference management
- Statistics calculations

### Integration Tests
- System integration (screen recording, idle detection)
- AppleScript functionality
- Shortcuts integration

### UI Tests
- User flows (setup, taking breaks, preferences)
- Accessibility compliance
- Multi-monitor scenarios

### Manual Testing
- Real-world usage scenarios
- Different macOS versions
- Various hardware configurations
- Accessibility testing

---

## Future Vision

- **Cross-platform**: Windows, Linux versions
- **Browser extension**: Remind users during web browsing
- **API**: Let other apps trigger breaks
- **Integrations**: Slack status, calendar blocking
- **AI wellness coach**: Personalized health recommendations
- **Community features**: Share custom backgrounds, messages
- **Gamification**: Achievements, challenges (done right)

---

## Getting Started (For Development)

```bash
# Clone the repository
git clone https://github.com/christyjacob4/librelook.git

# Open in Xcode
open librelook.xcodeproj

# Install dependencies (if using SPM)
# Dependencies are managed in Xcode

# Build and run
# Cmd+R in Xcode
```

---

## Contributing

This project aims to help people maintain their health while working. Contributions that align with our philosophy of being helpful, non-intrusive, and beautiful are welcome.

---

## License

[TBD - Consider MIT, Apache 2.0, or GPL depending on project goals]

---

## Feature TODO List

### General & Settings
- [x] 1. Wire up Launch at Login using ServiceManagement framework
- [x] 2. Add "Reset All Settings to Defaults" button in General settings
- [x] 3. Add auto-start timer on app launch toggle
- [x] 4. Add weekend mode toggle to disable breaks on weekends
- [x] 5. Add daily break goal setting (target number of breaks)
- [x] 6. Show help text under Work Interval slider
- [x] 7. Show help text under Break Duration slider
- [x] 8. Add privacy note in About section
- [x] 9. Show actual bundle version from Info.plist in About
- [x] 10. Add link to project website in About section

### Notifications & Sound
- [x] 11. Add "Test Notification" button to preview break notifications
- [x] 12. Add break start sound toggle and picker
- [x] 13. Add break end sound toggle and picker
- [x] 14. Add volume control slider for notification sounds
- [x] 15. Show selected sound name preview label

### Appearance
- [x] 16. Show background type label overlay on live preview card
- [x] 17. Add hover highlight effect on photo thumbnails
- [x] 18. Add "Remove All Photos" button for user photos
- [x] 19. Add reduce motion accessibility toggle in Appearance
- [x] 20. Add custom break message text field in Appearance

### Break Screen
- [x] 21. Show break count for today on break screen ("Break #5 today")
- [x] 22. Add rotating motivational wellness quotes on break screen
- [x] 23. Add breathing guide prompt text on break screen
- [x] 24. Add progress ring around the break countdown timer
- [x] 25. Add break warmup countdown overlay (3... 2... 1...)
- [x] 26. Add strict mode toggle that hides skip button during breaks
- [x] 27. Show remaining snoozes count on break screen
- [x] 28. Show keyboard shortcut hints on break screen
- [x] 29. Add fade-in animation when break screen appears
- [x] 30. Show current clock time on break screen
- [x] 31. Add "Look at something 20 feet away" tip on break screen
- [x] 32. Add gentle pulse animation to the eyes icon on break screen
- [x] 33. Add stretch reminder text rotation on break screen
- [x] 34. Long break configuration — every N short breaks triggers a longer break
- [x] 35. Play break start/end sounds when break transitions occur

### Menu Bar
- [x] 36. Menu bar icon color tint based on timer state
- [x] 37. Show estimated next break time in menu bar popover
- [x] 38. Show total focus time today in menu bar header
- [x] 39. Add micro-break quick action button (5-second break)
- [x] 40. Show "No data yet" empty state in Stats tab when no breaks taken
- [x] 41. Add date header ("Today") in Stats tab
- [x] 42. Add daily goal progress indicator in Stats tab

### Timer & Logic
- [x] 43. Snooze limit configuration (1-5 snoozes per break cycle)
- [x] 44. Configurable snooze duration (30s, 60s, 120s)
- [x] 45. Auto-resume timer after returning from idle
- [x] 46. Custom timer presets (20-20-20 Rule, Pomodoro, Extended Focus)
- [x] 47. Pause indicator — "Paused" badge in menu bar popover

### Data & Statistics
- [x] 48. Session history log (last 20 breaks with timestamps)
- [x] 49. Export statistics to CSV file
- [x] 50. Weekly mini bar chart (7-day break history) in Stats tab

---

**Remember**: This isn't just a break reminder app. It's a wellness companion that respects the user's time, understands their workflow, and genuinely helps them maintain their health. Every decision should be made with the user's wellbeing in mind.
