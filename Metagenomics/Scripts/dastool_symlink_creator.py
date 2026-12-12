#!/usr/bin/env python3
"""
Script to create symbolic links of DASTool bins with standardized naming.

This script:
1. Reads subdirectories from input_dir
2. For each subdirectory, finds the corresponding *_DASTool_bins folder
3. Creates symbolic links with standardized names (sample_name_N.fa)
4. Generates a TSV file mapping new names to original names
"""

import argparse
import os
from pathlib import Path


def main():
    # Parse command-line arguments
    parser = argparse.ArgumentParser(
        description="Create symbolic links of DASTool bins with standardized naming"
    )
    parser.add_argument(
        "--input_dir",
        required=True,
        type=str,
        help="Input directory containing subdirectories with DASTool bins"
    )
    parser.add_argument(
        "--output_dir",
        required=True,
        type=str,
        help="Output directory for symbolic links and mapping file"
    )
    
    args = parser.parse_args()
    
    input_dir = Path(args.input_dir)
    output_dir = Path(args.output_dir)
    
    # Validate input directory
    if not input_dir.exists():
        raise FileNotFoundError(f"Input directory does not exist: {input_dir}")
    
    if not input_dir.is_dir():
        raise NotADirectoryError(f"Input path is not a directory: {input_dir}")
    
    # Create output directory if it doesn't exist
    output_dir.mkdir(parents=True, exist_ok=True)
    
    # Create unbinned subdirectory
    unbinned_dir = output_dir / "unbinned"
    unbinned_dir.mkdir(parents=True, exist_ok=True)
    
    # List to store mapping information
    mappings = []
    unbinned_mappings = []
    
    # Get all subdirectories in input_dir
    subdirectories = sorted([d for d in input_dir.iterdir() if d.is_dir()])
    
    for subdir in subdirectories:
        subdir_name = subdir.name
        dastool_bins_dir = subdir / f"{subdir_name}_DASTool_bins"
        
        # Check if the DASTool bins directory exists
        if not dastool_bins_dir.exists():
            print(f"Warning: DASTool bins directory not found for {subdir_name}: {dastool_bins_dir}")
            continue
        
        # Get all .fa files, excluding unbinned.fa
        fa_files = sorted([
            f for f in dastool_bins_dir.glob("*.fa")
            if f.name != "unbinned.fa"
        ])
        
        # Create symbolic links with standardized names
        for idx, fa_file in enumerate(fa_files, start=1):
            # Create the new symlink name
            symlink_name = f"{subdir_name}_{idx}.fa"
            symlink_path = output_dir / symlink_name
            
            # Remove existing symlink if it exists
            if symlink_path.exists() or symlink_path.is_symlink():
                symlink_path.unlink()
            
            # Create the symbolic link with absolute path
            symlink_path.symlink_to(fa_file.resolve())
            
            # Add to mappings
            mappings.append((symlink_name, fa_file.name))
            print(f"Created symlink: {symlink_name} -> {fa_file.name}")
        
        # Create symbolic link for unbinned.fa if it exists
        unbinned_file = dastool_bins_dir / "unbinned.fa"
        if unbinned_file.exists():
            unbinned_symlink_name = f"{subdir_name}_unbinned.fa"
            unbinned_symlink_path = unbinned_dir / unbinned_symlink_name
            
            # Remove existing symlink if it exists
            if unbinned_symlink_path.exists() or unbinned_symlink_path.is_symlink():
                unbinned_symlink_path.unlink()
            
            # Create the symbolic link with absolute path
            unbinned_symlink_path.symlink_to(unbinned_file.resolve())
            
            # Add to unbinned mappings
            unbinned_mappings.append((unbinned_symlink_name, unbinned_file.name))
            print(f"Created unbinned symlink: {unbinned_symlink_name} -> {unbinned_file.name}")
    
    # Write the mapping file
    mapping_file = output_dir / "fasta_ids.tsv"
    with open(mapping_file, 'w') as f:
        f.write("symlink_name\toriginal_name\n")
        for symlink_name, original_name in mappings:
            f.write(f"{symlink_name}\t{original_name}\n")
        # Add unbinned mappings
        for symlink_name, original_name in unbinned_mappings:
            f.write(f"unbinned/{symlink_name}\t{original_name}\n")
    
    print(f"\nMapping file created: {mapping_file}")
    print(f"Total symbolic links created: {len(mappings)}")
    print(f"Total unbinned symbolic links created: {len(unbinned_mappings)}")


if __name__ == "__main__":
    main()
