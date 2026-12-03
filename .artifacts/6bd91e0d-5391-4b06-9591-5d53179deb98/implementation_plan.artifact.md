# Refactor UI Sizing and Spacing to AppSpacing and AppSizes

The goal is to replace hardcoded values for spacing, padding, font sizes, border radii, and icon sizes with the newly defined constants in `AppSpacing` and `AppSizes`. This will ensure consistency across the application and make it easier to maintain the design system.

## User Review Required

> [!IMPORTANT]
> Some values in the code might not exactly match the provided mapping (e.g., `fontSize: 15` or `Icon(size: 20)`). In these cases, I will map to the closest available constant from `AppSizes` or `AppSpacing` to maintain the design system's integrity, unless otherwise specified.

> [!WARNING]
> I will need to add imports for `app_spacing.dart` and `app_sizes.dart` in many files. I will ensure these are added correctly.

## Proposed Changes

### Global UI Refactoring

I will apply the following mapping across all screen files:

| Type | Hardcoded Pattern | Replacement |
| :--- | :--- | :--- |
| **SizedBox Height** | `SizedBox(height: 4)` | `AppSpacing.hXS` |
| | `SizedBox(height: 8)` | `AppSpacing.hSM` |
| | `SizedBox(height: 12)` | `AppSpacing.hMD` |
| | `SizedBox(height: 16)` | `AppSpacing.hLG` |
| | `SizedBox(height: 20)` | `AppSpacing.hXL` |
| | `SizedBox(height: 24)` | `AppSpacing.hXX` |
| | `SizedBox(height: 32)` | `AppSpacing.hXXL` |
| **SizedBox Width** | `SizedBox(width: 4)` | `AppSpacing.wXS` |
| | `SizedBox(width: 8)` | `AppSpacing.wSM` |
| | `SizedBox(width: 12)` | `AppSpacing.wMD` |
| | `SizedBox(width: 16)` | `AppSpacing.wLG` |
| | `SizedBox(width: 20)` | `AppSpacing.wXL` |
| **Padding/Margin** | `EdgeInsets.all(12)` | `AppSpacing.cardPaddingSM` |
| | `EdgeInsets.all(16)` | `AppSpacing.cardPadding` |
| | `EdgeInsets.symmetric(horizontal: width * 0.05)` | `AppSpacing.screenPadding` |
| | `EdgeInsets.symmetric(horizontal: width * 0.04)` | `EdgeInsets.symmetric(horizontal: AppSizes.w(4))` |
| **Typography** | `fontSize: 10` | `AppSizes.xs` |
| | `fontSize: 12` | `AppSizes.sm` |
| | `fontSize: 14` | `AppSizes.md` |
| | `fontSize: 16` | `AppSizes.lg` |
| | `fontSize: 18` | `AppSizes.xl` |
| | `fontSize: 20` | `AppSizes.xl2` |
| | `fontSize: 24` | `AppSizes.xl3` |
| | `fontSize: 28` | `AppSizes.xl4` |
| **Border Radius** | `BorderRadius.circular(8)` | `AppSizes.radiusSM` |
| | `BorderRadius.circular(12)` | `AppSizes.radiusMD` |
| | `BorderRadius.circular(16)` | `AppSizes.radiusLG` |
| | `BorderRadius.circular(20)` | `AppSizes.radiusXL` |
| | `BorderRadius.circular(30)` | `AppSizes.radiusXXL` |
| **Icon Size** | `Icon(size: 18)` | `AppSizes.iconSM` |
| | `Icon(size: 22)` | `AppSizes.iconMD` |
| | `Icon(size: 28)` | `AppSizes.iconLG` |
| **Dynamic Sizing** | `height * 0.02` | `AppSizes.h(2)` |
| | `width * 0.05` | `AppSizes.w(5)` |

---

### Phase 1: Primary Screen Refactoring
I will start with the most critical screens:
- #### [MODIFY] [WritePrescriptionScreen.dart](file:///D:/projects/shafy/lib/WritePrescription/WritePrescriptionScreen.dart)
- #### [MODIFY] [doctor_home_screen.dart](file:///D:/projects/shafy/lib/Screens/HomeScreens/Doctor_Home/doctor_home_screen.dart)
- #### [MODIFY] [patient_home_screen.dart](file:///D:/projects/shafy/lib/Screens/HomeScreens/Patient_Home/patient_home_screen.dart)
- #### [MODIFY] [doctor_details_screen.dart](file:///D:/projects/shafy/lib/Screens/HomeScreens/Doctor_Home/doctor_details_screen.dart)

### Phase 2: Secondary Screens and Widgets
I will then proceed to other screens in `lib/Screens` and common widgets in `lib/widget`.

## Verification Plan

### Manual Verification
1.  Verify that the layout remains visually consistent after the refactor.
2.  Check that the screen scaling works as expected on different screen sizes (since `AppSizes` uses `MediaQuery`).
3.  Ensure no imports are missing and the project builds successfully.
