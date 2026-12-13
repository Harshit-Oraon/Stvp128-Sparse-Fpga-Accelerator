#!/usr/bin/env python3
"""
generate_test_image.py - Synthetic 128x128 Image Generator for Sparse Tensor Benchmark
Creates realistic sparse edge, gradient, and feature maps for Project 2.
"""

import numpy as np

def generate_edge_map(size=128, threshold=0.85):
    """Generates a 128x128 sparse edge map resembling Sobel/Canny output."""
    np.random.seed(42)
    # Create background grid
    y, x = np.ogrid[:size, :size]
    # Circle edges
    center_y, center_x = size // 2, size // 2
    r2 = (x - center_x)**2 + (y - center_y)**2
    circle = np.logical_and(r2 >= 35**2, r2 <= 42**2)
    
    # Diagonal lines
    diag1 = np.abs(x - y) <= 1
    diag2 = np.abs(x + y - size) <= 1
    
    # Combined pattern
    edges = np.logical_or(circle, np.logical_or(diag1, diag2))
    
    # Convert to signed 8-bit activations [-127, 127]
    activations = np.zeros((size, size), dtype=np.int8)
    nonzero_count = np.sum(edges)
    activations[edges] = np.random.randint(20, 127, size=nonzero_count, dtype=np.int8)
    
    sparsity = 100.0 * (1.0 - (nonzero_count / (size * size)))
    return activations, sparsity

def main():
    act, sparsity = generate_edge_map(128)
    print(f"[Generator] Created 128x128 Edge Map: Sparsity = {sparsity:.2f}%")
    print(f"[Generator] Total Elements: {act.size}, Nonzero: {np.count_nonzero(act)}")
    
    # Save as binary file
    act.tofile("E:/Vivado/Project/project_2/test_data/edge_map_128x128.bin")
    print("[Generator] Saved to E:/Vivado/Project/project_2/test_data/edge_map_128x128.bin")

if __name__ == "__main__":
    main()

