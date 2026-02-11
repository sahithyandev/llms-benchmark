#!/usr/bin/env python3
"""
Visualize benchmark results from the JSON summary files.
"""

import json
import os
import glob
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
from pathlib import Path


def load_benchmark_data(results_dir="results"):
    """Load all benchmark JSON files into a pandas DataFrame."""
    json_files = glob.glob(os.path.join(results_dir, "*", "benchmark_data.json"))

    if not json_files:
        print(f"No benchmark JSON files found in {results_dir}")
        return None

    data = []
    for json_file in json_files:
        try:
            with open(json_file, "r") as f:
                benchmark_data = json.load(f)
                # Extract directory name for reference
                benchmark_data["result_dir"] = os.path.basename(
                    os.path.dirname(json_file)
                )
                data.append(benchmark_data)
        except Exception as e:
            print(f"Error loading {json_file}: {e}")

    return pd.DataFrame(data)


def create_visualizations(df, output_dir="results/plots"):
    """Create various visualizations from benchmark data."""
    os.makedirs(output_dir, exist_ok=True)

    # Set style
    plt.style.use("default")
    sns.set_palette("husl")

    # 1. Duration by Model
    plt.figure(figsize=(12, 6))
    if len(df["model"].unique()) > 1:
        sns.barplot(data=df, x="model", y="duration_seconds", hue="prompt_file")
        plt.title("Benchmark Duration by Model and Prompt")
        plt.xticks(rotation=45)
    else:
        sns.barplot(data=df, x="prompt_file", y="duration_seconds")
        plt.title(f"Benchmark Duration for {df['model'].iloc[0]}")
        plt.xticks(rotation=45)
    plt.ylabel("Duration (seconds)")
    plt.tight_layout()
    plt.savefig(os.path.join(output_dir, "duration_by_model.png"), dpi=300)
    plt.close()

    # 2. Memory Usage Comparison
    if "max_memory_bytes" in df.columns and (df["max_memory_bytes"] > 0).any():
        plt.figure(figsize=(12, 6))
        df["max_memory_mb"] = df["max_memory_bytes"] / (1024 * 1024)
        # Filter out zero values for better visualization
        memory_df = df[df["max_memory_bytes"] > 0]
        if len(memory_df) > 0:
            if len(memory_df["model"].unique()) > 1:
                sns.barplot(
                    data=memory_df, x="model", y="max_memory_mb", hue="prompt_file"
                )
                plt.title("Maximum Memory Usage by Model and Prompt")
                plt.xticks(rotation=45)
            else:
                sns.barplot(data=memory_df, x="prompt_file", y="max_memory_mb")
                plt.title(f"Maximum Memory Usage for {memory_df['model'].iloc[0]}")
                plt.xticks(rotation=45)
            plt.ylabel("Max Memory (MB)")
            plt.tight_layout()
            plt.savefig(os.path.join(output_dir, "memory_usage.png"), dpi=300)
        plt.close()

    # 3. Duration vs Memory Scatter Plot
    if "max_memory_bytes" in df.columns and (df["max_memory_bytes"] > 0).any():
        plt.figure(figsize=(10, 6))
        df["max_memory_mb"] = df["max_memory_bytes"] / (1024 * 1024)
        # Filter out zero values for better visualization
        memory_df = df[df["max_memory_bytes"] > 0]
        if len(memory_df) > 0:
            sns.scatterplot(
                data=memory_df,
                x="duration_seconds",
                y="max_memory_mb",
                hue="model",
                style="prompt_file",
                s=100,
            )
            plt.title("Duration vs Memory Usage")
            plt.xlabel("Duration (seconds)")
            plt.ylabel("Max Memory (MB)")
            plt.legend(bbox_to_anchor=(1.05, 1), loc="upper left")
            plt.tight_layout()
            plt.savefig(os.path.join(output_dir, "duration_vs_memory.png"), dpi=300)
        plt.close()

    # 4. Summary Table
    plt.figure(figsize=(14, 8))
    df_display = df.copy()
    if "max_memory_bytes" in df_display.columns:
        df_display["max_memory_mb"] = (
            df_display["max_memory_bytes"] / (1024 * 1024)
        ).round(2)

    # Create a summary table
    summary_cols = ["model", "prompt_file", "duration_seconds"]
    if (
        "max_memory_mb" in df_display.columns
        and (df_display["max_memory_bytes"] > 0).any()
    ):
        summary_cols.append("max_memory_mb")

    ax = plt.subplot(111)
    ax.axis("tight")
    ax.axis("off")

    table_data = df_display[summary_cols].round(2)
    table = ax.table(
        cellText=table_data.values,
        colLabels=table_data.columns,
        cellLoc="center",
        loc="center",
    )
    table.auto_set_font_size(False)
    table.set_fontsize(10)
    table.scale(1.2, 1.5)

    plt.title("Benchmark Results Summary", pad=20)
    plt.savefig(
        os.path.join(output_dir, "summary_table.png"), dpi=300, bbox_inches="tight"
    )
    plt.close()

    print(f"Visualizations saved to {output_dir}/")


def print_summary(df):
    """Print a text summary of the benchmark results."""
    print("\n" + "=" * 60)
    print("BENCHMARK RESULTS SUMMARY")
    print("=" * 60)

    print(f"Total benchmarks run: {len(df)}")
    print(f"Models tested: {', '.join(df['model'].unique())}")
    print(f"Prompts used: {', '.join(df['prompt_file'].unique())}")

    print("\nResults by model:")
    for model in df["model"].unique():
        model_data = df[df["model"] == model]
        avg_duration = model_data["duration_seconds"].mean()
        print(f"  {model}: {len(model_data)} runs, avg duration: {avg_duration:.2f}s")

    if "max_memory_bytes" in df.columns and (df["max_memory_bytes"] > 0).any():
        print("\nMemory usage:")
        df["max_memory_mb"] = df["max_memory_bytes"] / (1024 * 1024)
        memory_data = df[df["max_memory_bytes"] > 0]
        print(f"  Average max memory: {memory_data['max_memory_mb'].mean():.2f} MB")
        print(f"  Max memory used: {memory_data['max_memory_mb'].max():.2f} MB")

    print("\n" + "=" * 60)


def main():
    """Main function to load data and create visualizations."""
    import sys

    # Load benchmark data
    results_dir = sys.argv[1] if len(sys.argv) > 1 else "results"
    df = load_benchmark_data(results_dir)

    if df is None or df.empty:
        print("No benchmark data found. Run some benchmarks first!")
        return

    # Print summary
    print_summary(df)

    # Create visualizations in user-owned directory
    output_dir = f"{results_dir}/plots"
    create_visualizations(df, output_dir)

    # Save combined data as CSV for further analysis
    csv_file = f"{results_dir}/combined_benchmark_data.csv"
    df.to_csv(csv_file, index=False)
    print(f"Combined data saved to {csv_file}")


if __name__ == "__main__":
    main()
