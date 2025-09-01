#!/usr/bin/env python3

import sys
import os
import argparse
import yaml
from pathlib import Path

def merge_template(base_template_path, service_type_dir, output_path, service_name):
    """Merge base template with service-specific parts"""
    
    # Read the base template
    with open(base_template_path, 'r') as f:
        template_content = f.read()
    
    # Read service type configuration to get health_check_path and other variables
    service_config_path = os.path.join(service_type_dir, 'config.yml')
    service_config = {}
    if os.path.exists(service_config_path):
        with open(service_config_path, 'r') as f:
            service_config = yaml.safe_load(f) or {}
        print(f"  ✓ Loaded service config from {service_config_path}")
    
    # Read the service-config.yml to get container_type
    deployment_dir = os.path.dirname(output_path)
    service_config_yml_path = os.path.join(deployment_dir, 'service-config.yml')
    container_type = 'lxc'  # Default to lxc
    if os.path.exists(service_config_yml_path):
        with open(service_config_yml_path, 'r') as f:
            deployment_config = yaml.safe_load(f) or {}
            container_type = deployment_config.get('container_type', 'lxc')
        print(f"  ✓ Detected container_type: {container_type}")
    
    # Extract health_check_path from service type config only (if it exists)
    # Note: service-config.yml overrides happen at runtime via Ansible vars_files
    health_check_path = service_config.get('health_check_path')
    
    # Add health_check_path as a variable in ALL plays that have vars_files (only if defined in config.yml)
    if health_check_path:
        lines = template_content.split('\n')
        modified_lines = []
        i = 0
        plays_updated = 0
        
        while i < len(lines):
            line = lines[i]
            modified_lines.append(line)
            
            # Check if this line starts a vars_files section
            if 'vars_files:' in line and line.strip().startswith('vars_files:'):
                # Copy the vars_files section
                i += 1
                while i < len(lines) and (lines[i].startswith('    -') or lines[i].strip() == ''):
                    modified_lines.append(lines[i])
                    i += 1
                
                # Check if there's already a vars section
                has_vars_section = False
                if i < len(lines) and lines[i].strip().startswith('vars:'):
                    has_vars_section = True
                    modified_lines.append(lines[i])  # Add the existing vars: line
                    i += 1
                    # Add health_check_path to existing vars section
                    modified_lines.append(f"    health_check_path: \"{health_check_path}\"")
                    plays_updated += 1
                else:
                    # Create new vars section with health_check_path
                    modified_lines.append("  ")
                    modified_lines.append("  vars:")
                    modified_lines.append(f"    health_check_path: \"{health_check_path}\"")
                    plays_updated += 1
                
                continue
            
            i += 1
        
        template_content = '\n'.join(modified_lines)
        print(f"  ✓ Set health_check_path to '{health_check_path}' in {plays_updated} play(s)")
    else:
        print(f"  ✓ No health_check_path defined in config.yml, using template defaults")
    
    # Define the include patterns and their corresponding files with conditional blocks
    includes = {
        "runtime_install": {
            "file": "runtime_install.yml.j2",
            "start_pattern": "# SERVICE-SPECIFIC INJECTION POINT: Runtime Installation\n    {% if service_runtime_install is defined and service_runtime_install %}\n    {% include 'service-parts/runtime_install.yml.j2' %}\n    {% endif %}",
            "simple_pattern": "{% include 'service-parts/runtime_install.yml.j2' %}"
        },
        "dependency_install": {
            "file": "dependency_install.yml.j2", 
            "start_pattern": "# SERVICE-SPECIFIC INJECTION POINT: Dependency Installation\n    {% if service_dependency_install is defined and service_dependency_install %}\n    {% include 'service-parts/dependency_install.yml.j2' %}\n    {% endif %}",
            "simple_pattern": "{% include 'service-parts/dependency_install.yml.j2' %}"
        },
        "build_tasks": {
            "file": "build_tasks.yml.j2",
            "start_pattern": "# SERVICE-SPECIFIC INJECTION POINT: Build Tasks\n    {% if service_build_tasks is defined and service_build_tasks %}\n    {% include 'service-parts/build_tasks.yml.j2' %}\n    {% endif %}",
            "simple_pattern": "{% include 'service-parts/build_tasks.yml.j2' %}"
        },
        "redeploy_tasks": {
            "file": "redeploy_tasks.yml.j2",
            "start_pattern": "# SERVICE-SPECIFIC INJECTION POINT: Redeployment Tasks\n    {% if service_redeploy_tasks is defined and service_redeploy_tasks %}\n    {% include 'service-parts/redeploy_tasks.yml.j2' %}\n    {% endif %}",
            "simple_pattern": "{% include 'service-parts/redeploy_tasks.yml.j2' %}"
        },
        "health_check": {
            "file": "health_check.yml.j2",
            "start_pattern": "# SERVICE-SPECIFIC INJECTION POINT: Health Check\n    {% if service_health_check is defined and service_health_check %}\n    {% include 'service-parts/health_check.yml.j2' %}\n    {% endif %}",
            "simple_pattern": "{% include 'service-parts/health_check.yml.j2' %}"
        }
    }
    
    # Also handle the systemd service conditional blocks
    systemd_conditionals = [
        {
            "start": "# SERVICE-SPECIFIC INJECTION POINT: Systemd Service\n    {% if service_systemd_service is defined and service_systemd_service %}",
            "end": "    {% endif %}"
        },
        {
            "start": "    # SERVICE STATUS CHECKS (only if systemd service is enabled)\n    {% if service_systemd_service is defined and service_systemd_service %}",
            "end": "    {% endif %}"
        }
    ]
    
    # Find and remove all systemd conditional blocks
    for conditional in systemd_conditionals:
        systemd_conditional_start = conditional["start"]
        systemd_conditional_end = conditional["end"]
        
        if systemd_conditional_start in template_content:
            start_pos = template_content.find(systemd_conditional_start)
            end_pos = template_content.find(systemd_conditional_end, start_pos)
            if end_pos != -1:
                # Extract the content between the conditionals
                systemd_content = template_content[start_pos + len(systemd_conditional_start):end_pos]
                # Replace the entire conditional block with just the content
                if "SERVICE STATUS CHECKS" in systemd_conditional_start:
                    replacement = f"    # SERVICE STATUS CHECKS (only if systemd service is enabled){systemd_content}"
                else:
                    replacement = f"# SERVICE-SPECIFIC INJECTION POINT: Systemd Service{systemd_content}"
                template_content = template_content[:start_pos] + replacement + template_content[end_pos + len(systemd_conditional_end):]
                print(f"  ✓ Removed systemd service conditional block")
    
    # Handle container type conditional logic
    container_conditional_start = "    {% if container_type == 'qemu' %}"
    container_conditional_middle = "    {% else %}"
    container_conditional_end = "    {% endif %}"
    
    if container_conditional_start in template_content:
        start_pos = template_content.find(container_conditional_start)
        middle_pos = template_content.find(container_conditional_middle, start_pos)
        end_pos = template_content.find(container_conditional_end, middle_pos)
        
        if middle_pos != -1 and end_pos != -1:
            # Extract QEMU and LXC content (preserve leading/trailing whitespace)
            qemu_content = template_content[start_pos + len(container_conditional_start):middle_pos]
            lxc_content = template_content[middle_pos + len(container_conditional_middle):end_pos]
            
            # Choose the appropriate content based on container_type
            if container_type == 'qemu':
                selected_content = qemu_content
                print(f"  ✓ Selected QEMU container management tasks")
            else:
                selected_content = lxc_content
                print(f"  ✓ Selected LXC container management tasks")
            
            # The content already has proper indentation from the base template, just use it as-is
            replacement = selected_content
            
            # Replace the entire conditional block
            template_content = template_content[:start_pos] + replacement + template_content[end_pos + len(container_conditional_end):]
    
    # Replace each include with the actual file content
    for include_name, include_info in includes.items():
        filename = include_info["file"]
        service_file_path = os.path.join(service_type_dir, filename)
        
        if os.path.exists(service_file_path):
            # Read the service-specific file
            with open(service_file_path, 'r') as f:
                service_content = f.read()
            
            # Try to replace the full conditional block first
            if include_info["start_pattern"] in template_content:
                # Indent the service content to match the task list indentation (4 spaces)
                # Remove any trailing whitespace and ensure proper indentation
                lines = service_content.strip().split('\n')
                indented_lines = []
                for line in lines:
                    if line.strip():  # Only indent non-empty lines
                        indented_lines.append('    ' + line)
                    else:
                        indented_lines.append('')
                indented_content = '\n'.join(indented_lines)
                replacement = f"    # SERVICE-SPECIFIC INJECTION POINT: {include_name.replace('_', ' ').title()}\n{indented_content}"
                template_content = template_content.replace(include_info["start_pattern"], replacement)
                print(f"  ✓ Included {filename} (with conditional)")
            # Fallback to simple include replacement
            elif include_info["simple_pattern"] in template_content:
                # Indent the service content to match the task list indentation (4 spaces)
                lines = service_content.strip().split('\n')
                indented_lines = []
                for line in lines:
                    if line.strip():  # Only indent non-empty lines
                        indented_lines.append('    ' + line)
                    else:
                        indented_lines.append('')
                indented_content = '\n'.join(indented_lines)
                template_content = template_content.replace(include_info["simple_pattern"], indented_content)
                print(f"  ✓ Included {filename} (simple)")
            else:
                print(f"  - Pattern not found for {filename}")
        else:
            # Remove the conditional block or simple include if file doesn't exist
            if include_info["start_pattern"] in template_content:
                template_content = template_content.replace(include_info["start_pattern"], "")
                print(f"  - Removed conditional block for {filename} (not found)")
            elif include_info["simple_pattern"] in template_content:
                template_content = template_content.replace(include_info["simple_pattern"], "")
                print(f"  - Removed include for {filename} (not found)")
    
    # Write the merged template
    with open(output_path, 'w') as f:
        f.write(template_content)
    
    print(f"✅ Template merged successfully: {output_path}")
    return True

def main():
    parser = argparse.ArgumentParser(description='Merge Ansible templates')
    parser.add_argument('base_template', help='Path to base template file')
    parser.add_argument('service_type_dir', help='Path to service type directory')
    parser.add_argument('output_path', help='Path for output merged template')
    parser.add_argument('service_name', help='Service name')
    
    args = parser.parse_args()
    
    try:
        success = merge_template(args.base_template, args.service_type_dir, args.output_path, args.service_name)
        sys.exit(0 if success else 1)
    except Exception as e:
        print(f"❌ Error merging template: {e}")
        sys.exit(1)

if __name__ == '__main__':
    main()
