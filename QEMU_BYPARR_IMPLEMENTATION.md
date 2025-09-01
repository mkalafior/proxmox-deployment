# QEMU Byparr Implementation Plan

## Overview
This document outlines the steps required to implement QEMU VM support for Byparr deployments while maintaining existing LXC container functionality for other services. The goal is to simplify Byparr's complex browser automation setup by leveraging VM capabilities using conditional injection rather than separate deployment templates.

## Phase 1: Archive and Cleanup

### Step 1: Archive Old Byparr Template
**Action**: Create backup archive of existing byparr deployment templates
**Location**: `deployment-templates/service-types/`
**Tasks**:
- Create compressed archive `byparr.backup.tar` containing all current byparr template files
- Remove the existing `deployment-templates/service-types/byparr/` directory after successful archiving
- Verify archive integrity before deletion

## Phase 2: Create QEMU Management Tasks

### Step 2: Create QEMU Management Tasks
**File to create**: `deployment-templates/base/templates/qemu_management_tasks.yml`
**Description**: QEMU-specific VM management tasks including creation, startup, and IP discovery
**Requirements**:
- Replace all `/lxc/` API endpoints with `/qemu/` endpoints (e.g., `/nodes/{node}/qemu/{vmid}`)
- Modify VM creation parameters for QEMU:
  - Use `ide2` parameter for ISO mounting (boot media)
  - Use `scsi0` parameter for primary disk storage
  - Use `net0` with virtio driver for network interface
  - Include `agent=1` for QEMU guest agent support
- Update IP discovery logic to use QEMU guest agent network interfaces
- Handle QEMU-specific task monitoring and status checks
- Based on existing `container_management_tasks.yml` structure but adapted for VMs

### Step 3: Update Base Deployment Template for Conditional Container Management
**File to modify**: `deployment-templates/base/deploy.yml.j2`
**Description**: Enhance existing deployment template with conditional container management
**Requirements**:
- Add conditional logic around line 117 to select container management tasks based on `container_type` variable
- Use `qemu_management_tasks.yml` when `container_type == 'qemu'`
- Use existing `container_management_tasks.yml` when `container_type == 'lxc'` or undefined
- Maintain all other deployment phases unchanged (DNS, Cloudflare, health checks)
- Ensure compatibility with existing service injection points

## Phase 3: Create Simplified Byparr Templates

### Step 4: Create New Byparr Service Configuration
**File to create**: `deployment-templates/service-types/byparr/config.yml`
**Description**: Service type configuration forcing QEMU container type
**Requirements**:
- Set `container_type: qemu` to force VM deployment
- Define simplified browser dependencies (no container-specific packages)
- Remove Xvfb and virtual display requirements
- Set appropriate default resources (higher CPU/RAM for browser automation)
- Specify QEMU-compatible OS template preference

### Step 5: Create Simplified Runtime Installation
**File to create**: `deployment-templates/service-types/byparr/runtime_install.yml.j2`
**Description**: Dramatically simplified runtime installation for VM environment
**Requirements**:
- Install Python 3, pip, and basic system packages
- Add Google Chrome repository and install chrome-stable
- Install UV package manager
- **Install and configure QEMU guest agent** for proper Proxmox integration
- Remove all Xvfb, virtual display, and container-specific workarounds
- Eliminate complex fallback installation strategies
- Target approximately 50 lines vs current 267 lines

### Step 6: Create Simplified Systemd Service
**File to create**: `deployment-templates/service-types/byparr/systemd.service.j2`
**Description**: Clean systemd service definition for VM environment
**Requirements**:
- Remove Xvfb service dependencies
- Use standard `DISPLAY=:0` instead of virtual display
- Eliminate container-specific Chrome environment variables
- Remove complex Chrome binary path configurations
- Maintain security settings and resource limits

### Step 7: Create Supporting Byparr Templates
**Files to create**:
- `deployment-templates/service-types/byparr/dependency_install.yml.j2`
- `deployment-templates/service-types/byparr/health_check.yml.j2`
- `deployment-templates/service-types/byparr/restart.yml.j2`
- `deployment-templates/service-types/byparr/redeploy_tasks.yml.j2`

**Description**: Supporting templates adapted for VM environment
**Requirements**:
- Simplify dependency installation (no container workarounds needed)
- Update health checks for standard VM networking
- Modify restart procedures for VM-based services
- Streamline redeployment tasks without container complexities

## Phase 4: Update Generator Scripts

### Step 8: Update Main Generator Script
**File to modify**: `deployment-templates/generators/generate.sh`
**Description**: Add container type selection and service configuration
**Requirements**:
- Add `--container-type` command line parameter (optional, defaults based on service type)
- Set `container_type: qemu` automatically for byparr service type
- Add byparr to supported service types list
- Add guard to check if container-type is delivered
- Add guard to prevent from running lxc template in qemu mode and the oppsite
- Update help documentation to reflect new options
- Generate service-config.yml with appropriate container_type setting

### Step 9: Update Template Merger
**File to modify**: `deployment-templates/generators/merge_templates.py`
**Description**: Enhance template merging logic for container type awareness
**Requirements**:
- Read container_type from service configuration during template merging
- Use single base template (deploy.yml.j2) for both container types
- Ensure QEMU-specific service templates are properly included
- Maintain existing LXC template merging functionality
- Add validation for container type compatibility with service types

## Phase 5: Update Global Configuration

### Step 10: Update Global Configuration Defaults
**File to modify**: `deployment-templates/base/global-config.yml.j2`
**Description**: Add QEMU-specific default configurations
**Requirements**:
- Add `default_lxc_template` variable for existing LXC deployments (current Ubuntu template)
- Add `default_qemu_template` variable for VM deployments (e.g., `local:iso/debian-13-netinst.iso`)
- Add `container_type` variable that defaults to 'lxc' for backward compatibility
- Update `vm_os_template` to dynamically select based on container_type
- Document new configuration options in comments
- Ensure backward compatibility with existing deployments

## Phase 6: Update CLI Tool

### Step 11: Update Proxmox-Deploy CLI Core Functions
**File to modify**: `tools/proxmox-deploy`
**Description**: Add QEMU support to CLI management functions
**Requirements**:
- Add byparr to service type validation lists (lines around 486, 555, 587)
- Update interactive service creation to support container type selection
- Modify service type prompts to include byparr option
- Ensure redeployment and management commands support byparr

### Step 12: Update API Integration Functions
**File to modify**: `tools/proxmox-deploy`
**Description**: Make API calls container-type aware
**Requirements**:
- Update `service_ip_via_api` function (line ~302) to detect container type from service-config.yml
- Modify API URL construction to use `/lxc/` or `/qemu/` endpoints based on container_type
- Update `service_status_via_api` function (line ~332) for QEMU compatibility
- Add function to read container_type from service-config.yml files
- Enhance status reporting to indicate container type in output
- Maintain backward compatibility for existing LXC services (assume LXC if container_type not specified)

## Phase 7: Service Configuration Template

### Step 13: Update Service Configuration Template
**File to modify**: `deployment-templates/base/templates/service-config.yml.j2`
**Description**: Enhance existing service configuration template for container type support
**Requirements**:
- Add container_type parameter with appropriate defaults based on service_type
- Add conditional QEMU-specific VM configuration options (higher CPU/memory for byparr)
- Support dynamic OS template selection based on container_type
- Maintain compatibility with existing service configuration structure
- Include validation comments for required parameters

## Phase 8: Testing and Validation

### Step 14: Implementation Testing
**Actions required**:
- Generate test byparr service using new templates
- Verify generated files use correct QEMU templates and simplified configurations
- Test complete deployment cycle from generation to running service
- Validate VM creation, service startup, and health checks
- Confirm QEMU guest agent is properly installed and communicating with Proxmox
- Verify IP discovery works through guest agent network interface reporting
- Confirm browser automation works without container workarounds
- Test CLI management functions (status, logs, restart, cleanup)

## Expected Outcomes

### Complexity Reduction
- Byparr runtime installation: 267 lines → approximately 50 lines (80% reduction)
- Systemd service configuration: 15+ environment variables → 3-4 variables
- Browser setup: No Xvfb, no container flags, no fallback strategies
- Maintenance overhead: Significantly reduced for browser automation services
- Single deployment template: No separate QEMU deployment template needed

### System Benefits
- **Hybrid deployment**: LXC for simple services, QEMU for complex services
- **Better isolation**: Full kernel separation for browser automation
- **Standard behavior**: Normal Linux VM environment without container quirks
- **Simplified troubleshooting**: Standard VM debugging and management tools
- **Resource optimization**: VMs only where needed, containers for efficiency
- **Unified deployment flow**: Same template handles both container types via conditional logic

### Compatibility
- **Existing services**: No changes required for current LXC deployments
- **CLI tools**: Enhanced to support both container types seamlessly
- **Configuration**: Backward compatible with existing service configurations
- **Management**: Unified interface for both LXC and QEMU deployments
- **Template maintenance**: Single deployment template reduces maintenance overhead

## Implementation Notes

### Critical Requirements
- All existing LXC functionality must remain unchanged
- Byparr must be QEMU-only (no LXC option needed)
- Generator scripts must maintain backward compatibility
- CLI tools must handle both container types transparently

### Validation Criteria
- Successful byparr VM deployment with simplified configuration
- Browser automation working without container workarounds
- All CLI management functions operational for both container types
- No regression in existing LXC service deployments
- Proper cleanup and archival of old byparr templates
- QEMU guest agent properly configured for IP discovery
- Proxmox API integration working for both `/lxc/` and `/qemu/` endpoints

### Technical Implementation Details
- **QEMU VM Creation**: Use Proxmox API `/nodes/{node}/qemu` endpoint with parameters:
  - `ide2`: ISO mounting for boot media (e.g., `local:iso/debian-12-netinst.iso,media=cdrom`)
  - `scsi0`: Primary disk storage configuration (e.g., `local-lvm:32,format=qcow2`)
  - `net0`: Network interface with virtio driver (e.g., `virtio,bridge=vmbr0,firewall=1`)
  - `agent=1`: Enable QEMU guest agent for better host-guest communication
  - **Post-install**: QEMU guest agent must be installed in VM and enabled in Proxmox settings
- **IP Discovery**: Leverage QEMU guest agent network interface reporting
- **Conditional Logic**: Single deployment template with `{% if container_type == 'qemu' %}` blocks
- **Backward Compatibility**: Default to LXC behavior when container_type is undefined

This implementation plan provides a clear path to hybrid LXC/QEMU deployment capability while dramatically simplifying browser automation service management through conditional template injection rather than template duplication.

## Updated File Changes Summary

### Files to Create (8 files):
```
deployment-templates/base/templates/
└── qemu_management_tasks.yml

deployment-templates/service-types/byparr/
├── config.yml
├── runtime_install.yml.j2
├── dependency_install.yml.j2
├── systemd.service.j2
├── health_check.yml.j2
├── restart.yml.j2
└── redeploy_tasks.yml.j2

deployment-templates/service-types/
└── byparr.backup.tar (archive)
```

### Files to Modify (4 files):
```
deployment-templates/base/deploy.yml.j2              # Add conditional container management
deployment-templates/base/global-config.yml.j2      # Add QEMU defaults  
deployment-templates/generators/generate.sh         # Add container type support
tools/proxmox-deploy                                # Add QEMU API support
```

### Key Advantages of This Approach:
- **Single deployment template** handles both container types
- **Minimal code duplication** - only container management differs
- **Easier maintenance** - one template to update for deployment flow changes
- **Consistent behavior** - same deployment phases for both types
- **Simpler generator logic** - no template selection needed, just variable setting
