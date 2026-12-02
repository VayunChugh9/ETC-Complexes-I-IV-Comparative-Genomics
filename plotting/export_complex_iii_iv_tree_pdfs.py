#!/usr/bin/env python3
"""
Script to generate combined PDFs of phylogenetic trees for all respiratory complexes.
Each complex gets its own PDF with trees ordered appropriately.
"""

import os
import glob
from Bio import Phylo
import matplotlib.pyplot as plt
from reportlab.lib.pagesizes import A4
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Image, PageBreak
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.lib.units import inch
import tempfile
import shutil

def extract_subunit_name(filename):
    """Extract subunit name from filename."""
    basename = os.path.basename(filename)
    
    # Special case for bacterial added files
    if basename.startswith("Bacterial_Added_"):
        # Remove "Bacterial_Added_" prefix and "FinalHits.afa.nwk" suffix
        name = basename.replace("Bacterial_Added_", "").replace("FinalHits.afa.nwk", "")
        return f"Bacterial Added {name}"
    
    # Handle different file extensions
    if basename.endswith("FinalHits.afa.nwk"):
        name = basename.replace("FinalHits.afa.nwk", "")
    elif basename.endswith("FinalHits.afa.clipkit.nwk"):
        name = basename.replace("FinalHits.afa.clipkit.nwk", "")
    else:
        # Fallback - remove .nwk extension
        name = basename.replace(".nwk", "")
    
    return name

def create_tree_image(newick_file, output_image):
    """Create a tree image from Newick file."""
    try:
        # Read the tree using Bio.Phylo
        tree = Phylo.read(newick_file, "newick")
        
        # Create large matplotlib figure with extra width for labels
        fig, ax = plt.subplots(1, 1, figsize=(16, 14))
        
        # Set matplotlib parameters to prevent label truncation
        plt.rcParams['font.size'] = 8
        plt.rcParams['axes.labelsize'] = 8
        plt.rcParams['xtick.labelsize'] = 6
        plt.rcParams['ytick.labelsize'] = 6
        
        # Draw the tree with specific parameters for full label display
        Phylo.draw(tree, axes=ax, do_show=False, show_confidence=False,
                  label_func=lambda x: x.name if x.name else '',
                  label_colors=None)
        
        # Remove axes
        ax.set_axis_off()
        
        # Adjust the subplot to make room for labels
        plt.subplots_adjust(left=0.1, right=0.9, top=0.95, bottom=0.05)
        
        # Save the figure with extra padding for labels
        plt.savefig(output_image, dpi=150, bbox_inches='tight', format='png', 
                   facecolor='white', pad_inches=0.3)
        plt.close(fig)  # Explicitly close the figure
        
        return True
        
    except Exception as e:
        print(f"Error processing {newick_file}: {e}")
        plt.close('all')  # Close all figures on error
        return False

def get_complex_order(complex_name):
    """Get the ordering for subunits based on complex type."""
    
    if complex_name == "Complex I":
        return [
            "NAD1", "NAD2", "NAD3", "NAD4", "NAD4L", "NAD5", "NAD6", "NAD7", "NAD8", "NAD9", 
            "NAD10", "NAD11", "NDUFV1", "NDUFV2", "NDUFA12", "NDUFS4", "NDUFS6", "NDUFAB1", 
            "NDUFA1", "NDUFA2", "NDUFA5", "NDUFA6", "NDUFA8", "NDUFA9", "NDUFA11", "NDUFA13", 
            "NDUFB3", "NDUFB7", "NDUFB9", "NDUFB10", "NDUFB11", "NDUFS5", "NDUFA3", "NDUFA7", 
            "NDUFA10", "NDUFB1", "NDUFB2", "NDUFB4", "NDUFB5", "NDUFB6", "NDUFB8", "NDUFC1", 
            "NDUFC2", "NDUFV3", "NUXM", "NUUM", "NADNUBPL", "NADNDUFAF2", "NADNDUFAF3", 
            "NADNDUFAF4", "NADNDUFAF5", "NADNDUFAF6", "NADNDUFAF7", "NADNDUFAF8", "NADNDUFAF1", 
            "NADTIMMDC1", "NADECSIT", "NADACAD9", "NADTMEM126B", "NADTMEM186", "NADFOXRED1", 
            "NADDMAC1", "NADAIF"
        ]
    elif complex_name == "Complex II":
        return [
            "SDH1", "SDH2", "SDH3", "SDH4", "SDH5", "SDH6", "SDH7", "SDH8",
            "SDHAF1", "SDHAF2", "SDHAF3", "SDHAF4"
        ]
    elif complex_name == "Complex III":
        return [
            "QCR1", "QCR2", "QCR3", "QCR4", "QCR5", "QCR6", "QCR7", "QCR8", "QCR9", "QCR10",
            "CBP3", "LYRM7", "BCS1", "CBP6", "CBP4", "UQCC3", "CBP1", "CBP2", "CBS1", "CBS2",
            "TTC19", "COQ8", "CCMA", "CCMB", "CCMC", "CCMD", "CCME", "CCMF", "CCMH"
        ]
    elif complex_name == "Complex IV":
        return [
            "COX1", "COX2", "COX3", "COX4", "COX5A", "COX5B", "COX6A", "COX6B", "COX6C", "COX5C",
            "COX7A", "COX7B", "COX7C", "COX8", "COXFA4", "CMC1", "CMC2", "COA1", "COA2", "COA3",
            "COA4", "COA5", "COA6", "COA7", "COX10", "COX11", "COX14", "COX15", "COX16", "COX17",
            "COX18", "OXA1", "COX19", "COX20", "COX23", "PET100", "PET117", "TACO1", "FASTKD2",
            "SCO1", "SCO2", "SURF1"
        ]
    else:
        return []

def create_combined_pdf(newick_dir, output_pdf, complex_name):
    """Create a combined PDF from all Newick files in the directory."""
    
    # Get the custom order for this complex
    subunit_order = get_complex_order(complex_name)
    
    # Get all .nwk files
    all_nwk_files = glob.glob(os.path.join(newick_dir, "*.nwk"))
    
    # Create a mapping of subunit names to file paths
    file_mapping = {}
    bacterial_files = []
    combined_files = []
    
    for file_path in all_nwk_files:
        subunit_name = extract_subunit_name(file_path)
        if subunit_name.startswith("Bacterial Added"):
            bacterial_files.append(file_path)
        elif subunit_name.startswith("Combined"):
            combined_files.append(file_path)
        else:
            file_mapping[subunit_name] = file_path
    
    # Order files according to the specified order
    nwk_files = []
    
    # Add files in the specified order
    for subunit in subunit_order:
        if subunit in file_mapping:
            nwk_files.append(file_mapping[subunit])
    
    # Add any combined files
    nwk_files.extend(combined_files)
    
    # Add any bacterial files
    nwk_files.extend(bacterial_files)
    
    # Add any remaining files that weren't in the order list
    for file_path in all_nwk_files:
        if file_path not in nwk_files:
            nwk_files.append(file_path)
    
    if not nwk_files:
        print(f"No .nwk files found in {newick_dir}")
        return
    
    print(f"Found {len(nwk_files)} Newick files for {complex_name}")
    
    # Create PDF document
    doc = SimpleDocTemplate(output_pdf, pagesize=A4, 
                           topMargin=0.5*inch, bottomMargin=0.5*inch,
                           leftMargin=0.5*inch, rightMargin=0.5*inch)
    styles = getSampleStyleSheet()
    story = []
    
    # Create temporary directory for images
    temp_dir = tempfile.mkdtemp()
    
    try:
        for i, nwk_file in enumerate(nwk_files):
            print(f"Processing {i+1}/{len(nwk_files)}: {os.path.basename(nwk_file)}")
            
            # Extract subunit name
            subunit_name = extract_subunit_name(nwk_file)
            
            # Create temporary image file
            temp_image = os.path.join(temp_dir, f"tree_{i}.png")
            
            # Generate tree image
            success = create_tree_image(nwk_file, temp_image)
            
            if success and os.path.exists(temp_image):
                # Add title to PDF
                title_para = Paragraph(f"<b>{subunit_name}</b>", styles['Title'])
                story.append(title_para)
                story.append(Spacer(1, 0.2*inch))
                
                # Add image to PDF - adjusted size for wider trees with labels
                img = Image(temp_image, width=7.5*inch, height=8.5*inch)
                story.append(img)
                
                # Add page break except for last page
                if i < len(nwk_files) - 1:
                    story.append(PageBreak())
            else:
                print(f"Failed to generate image for {nwk_file}")
    
    finally:
        # Build PDF
        doc.build(story)
        
        # Clean up temporary directory
        shutil.rmtree(temp_dir)
    
    print(f"Combined PDF created: {output_pdf}")

def main():
    """Generate PDFs for Complex III and IV with corrected ordering."""
    base_path = "/Users/vayun/Desktop/Complexes I-IV/Trees"
    
    # Only regenerate Complex III and IV with corrected ordering
    complexes = [
        ("Complex III", "Complex III Trees"), 
        ("Complex IV", "Complex IV Trees")
    ]
    
    for complex_name, folder_name in complexes:
        print(f"\n=== Processing {complex_name} with corrected ordering ===")
        newick_dir = os.path.join(base_path, folder_name, "NewickTrees")
        output_pdf = os.path.join(base_path, f"{complex_name.replace(' ', '_')}_Trees_Combined.pdf")
        
        if os.path.exists(newick_dir):
            create_combined_pdf(newick_dir, output_pdf, complex_name)
        else:
            print(f"Directory not found: {newick_dir}")

if __name__ == "__main__":
    main()