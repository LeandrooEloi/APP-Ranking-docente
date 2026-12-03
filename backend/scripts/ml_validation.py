"""Análise de Ciência de Dados e Validação Cruzada sobre o banco ranking.db.

Executa:
1. Correlação de Spearman entre dimensões (Ensino, Pesquisa, Extensão e Nota Final).
2. Clusterização K-Means + PCA 2D com avaliação por Silhouette Score (k=2..6).
3. Validação Cruzada Estratificada (Stratified 5-Fold CV) com RandomForest e
   StandardScaler ajustado estritamente dentro de cada fold (zero data leakage),
   medindo acurácia, F1-Score ponderado, matriz de confusão e importância dos atributos.

Uso: python scripts/ml_validation.py
"""
import json
import sqlite3
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.cluster import KMeans
from sklearn.decomposition import PCA
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import (
    accuracy_score, classification_report, confusion_matrix, f1_score, silhouette_score,
)
from sklearn.model_selection import StratifiedKFold
from sklearn.preprocessing import StandardScaler

BASE_DIR = Path(__file__).resolve().parents[1]
DB_PATH = BASE_DIR / "data" / "ranking.db"
OUT_JSON = BASE_DIR / "data" / "processed" / "ml_validation_report.json"
PLOTS_DIR = BASE_DIR / "data" / "processed" / "plots"


def load_dataset(db_path: Path) -> pd.DataFrame:
    conn = sqlite3.connect(db_path)
    query = """
    SELECT
        t.id,
        t.name,
        t.department,
        t.has_research_data,
        s.teaching_score,
        s.research_score,
        s.extension_score,
        s.teaching_points,
        s.research_points,
        s.extension_points,
        s.final_score,
        s.rating,
        s.is_partial,
        COALESCE(ev.semesters, 0) AS eval_semesters,
        COALESCE(ev.total_students, 0) AS total_students,
        COALESCE(ri.total_qty, 0) AS research_items,
        COALESCE(ei.total_acts, 0) AS extension_activities,
        COALESCE(ei.total_prods, 0) AS extension_products
    FROM teachers t
    JOIN teacher_scores s ON s.teacher_id = t.id
    LEFT JOIN (
        SELECT teacher_id, COUNT(*) AS semesters, SUM(students_count) AS total_students
        FROM teaching_evaluations GROUP BY teacher_id
    ) ev ON ev.teacher_id = t.id
    LEFT JOIN (
        SELECT teacher_id, SUM(quantity) AS total_qty
        FROM research_indicators GROUP BY teacher_id
    ) ri ON ri.teacher_id = t.id
    LEFT JOIN (
        SELECT teacher_id, SUM(activity_count) AS total_acts, SUM(product_count) AS total_prods
        FROM extension_indicators GROUP BY teacher_id
    ) ei ON ei.teacher_id = t.id
    WHERE t.active = 1
    """
    df = pd.read_sql_query(query, conn)
    conn.close()
    return df


def main():
    PLOTS_DIR.mkdir(parents=True, exist_ok=True)
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)

    df = load_dataset(DB_PATH)
    print(f"Total de docentes avaliados carregados: {len(df)}")

    # 1. Correlação de Spearman entre dimensões
    corr_cols = ["teaching_score", "research_score", "extension_score", "final_score"]
    corr_df = df[corr_cols].corr(method="spearman").round(4)

    # 2. Clusterização K-Means + PCA nos docentes com todas as 3 dimensões
    df_complete = df.dropna(subset=["teaching_score", "research_score", "extension_score"]).copy()
    X_dims = df_complete[["teaching_score", "research_score", "extension_score"]].values
    scaler_km = StandardScaler()
    X_dims_scaled = scaler_km.fit_transform(X_dims)

    sil_by_k = {}
    for k in range(2, 7):
        km = KMeans(n_clusters=k, random_state=42, n_init=10)
        sil_by_k[str(k)] = round(float(silhouette_score(X_dims_scaled, km.fit_predict(X_dims_scaled))), 4)

    k_opt = 4
    km_final = KMeans(n_clusters=k_opt, random_state=42, n_init=15)
    df_complete["cluster_id"] = km_final.fit_predict(X_dims_scaled)
    centroids = pd.DataFrame(
        scaler_km.inverse_transform(km_final.cluster_centers_),
        columns=["ensino", "pesquisa", "extensao"],
    )

    # Rótulos interpretáveis baseados nos centróides
    centroids["soma"] = centroids.sum(axis=1)
    used_labels = {}
    high_idx = int(centroids["soma"].idxmax())
    low_idx = int(centroids["soma"].idxmin())
    used_labels[high_idx] = "Desempenho Alto / Equilibrado"
    used_labels[low_idx] = "Base em Consolidação"
    rem = [i for i in range(k_opt) if i not in used_labels]
    for idx in rem:
        row = centroids.loc[idx, ["ensino", "pesquisa", "extensao"]]
        dom = row.idxmax()
        if dom == "pesquisa":
            used_labels[idx] = "Foco em Pesquisa (Lattes)"
        elif dom == "ensino":
            used_labels[idx] = "Foco em Ensino (SIGAA)"
        else:
            used_labels[idx] = "Foco Extensionista"
    # Garantir rótulos únicos caso haja empate
    if len(set(used_labels.values())) < k_opt:
        for i in range(k_opt):
            if list(used_labels.values()).count(used_labels[i]) > 1:
                used_labels[i] = f"{used_labels[i]} ({i + 1})"

    df_complete["cluster_label"] = df_complete["cluster_id"].map(used_labels)

    pca = PCA(n_components=2, random_state=42)
    X_pca = pca.fit_transform(X_dims_scaled)
    var_exp = pca.explained_variance_ratio_ * 100

    plt.figure(figsize=(8.0, 5.2), dpi=180)
    palette = ["#4FC3F7", "#9CCC65", "#BA68C8", "#FF8A32"]
    for cid, label in used_labels.items():
        mask = df_complete["cluster_id"] == cid
        plt.scatter(
            X_pca[mask, 0], X_pca[mask, 1],
            label=f"{label} (n={int(mask.sum())})",
            alpha=0.68, s=26, c=palette[cid % len(palette)], edgecolors="none",
        )
    plt.title(f"Perfis Docentes Completos (K-Means k={k_opt} & PCA, n={len(df_complete)})", fontsize=11, fontweight="bold")
    plt.xlabel(f"PC1 ({var_exp[0]:.1f}% da variância)", fontsize=9)
    plt.ylabel(f"PC2 ({var_exp[1]:.1f}% da variância)", fontsize=9)
    plt.legend(fontsize=8, frameon=True, loc="best")
    plt.grid(True, linestyle="--", alpha=0.3)
    plt.tight_layout()
    plt.savefig(PLOTS_DIR / "clusters_pca.png")
    plt.close()

    # 3. Classificação Supervisionada + Validação Cruzada Estratificada 5-Fold (Zero Data Leakage)
    feat_cols = [
        "teaching_points", "eval_semesters", "total_students",
        "research_points", "research_items", "has_research_data",
        "extension_points", "extension_activities", "extension_products",
        "is_partial",
    ]
    feat_labels = [
        "Média Ensino (Shrinkage)", "Semestres Avaliados", "Discentes Avaliadores",
        "Pontos Pesquisa (Lattes)", "Qtd Indicadores Pesquisa", "Possui Base Pesquisa",
        "Pontos Extensão (Decaimento)", "Atividades Extensão", "Produtos Extensão",
        "Pontuação Parcial (Indicador)",
    ]

    df_ml = df.copy()
    for c in ["teaching_points", "research_points", "extension_points"]:
        df_ml[c] = df_ml[c].fillna(0.0)
    df_ml["has_research_data"] = df_ml["has_research_data"].astype(int)
    df_ml["is_partial"] = df_ml["is_partial"].astype(int)

    X = df_ml[feat_cols].values
    y = df_ml["rating"].values  # 1..5 estrelas

    skf = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
    fold_acc, fold_f1 = [], []
    y_true_all, y_pred_all = [], []

    for train_idx, test_idx in skf.split(X, y):
        scaler = StandardScaler()
        X_tr = scaler.fit_transform(X[train_idx])
        X_te = scaler.transform(X[test_idx])

        clf = RandomForestClassifier(
            n_estimators=150, max_depth=12, random_state=42, n_jobs=-1, class_weight="balanced_subsample"
        )
        clf.fit(X_tr, y[train_idx])
        pred = clf.predict(X_te)

        fold_acc.append(accuracy_score(y[test_idx], pred))
        fold_f1.append(f1_score(y[test_idx], pred, average="weighted"))
        y_true_all.extend(y[test_idx])
        y_pred_all.extend(pred)

    mean_acc = float(np.mean(fold_acc) * 100)
    std_acc = float(np.std(fold_acc) * 100)
    mean_f1 = float(np.mean(fold_f1) * 100)
    std_f1 = float(np.std(fold_f1) * 100)

    cm = confusion_matrix(y_true_all, y_pred_all, labels=[1, 2, 3, 4, 5])
    plt.figure(figsize=(6.4, 5.2), dpi=180)
    plt.imshow(cm, interpolation="nearest", cmap=plt.cm.Blues)
    plt.title(f"Matriz de Confusão (Stratified 5-Fold CV)\nAcurácia Média: {mean_acc:.2f}% ± {std_acc:.2f}%", fontsize=10, fontweight="bold")
    plt.colorbar(fraction=0.046, pad=0.04)
    ticks = np.arange(5)
    lbls = ["1★", "2★", "3★", "4★", "5★"]
    plt.xticks(ticks, lbls)
    plt.yticks(ticks, lbls)
    thresh = cm.max() / 2.0
    for i in range(5):
        for j in range(5):
            plt.text(j, i, str(cm[i, j]), ha="center", va="center",
                     color="white" if cm[i, j] > thresh else "#0f172a", fontweight="bold")
    plt.ylabel("Estrelas Reais")
    plt.xlabel("Estrelas Previstas (CV)")
    plt.tight_layout()
    plt.savefig(PLOTS_DIR / "confusion_matrix_cv.png")
    plt.close()

    # Feature Importance no modelo completo
    scaler_full = StandardScaler()
    clf_full = RandomForestClassifier(
        n_estimators=200, max_depth=12, random_state=42, n_jobs=-1, class_weight="balanced_subsample"
    )
    clf_full.fit(scaler_full.fit_transform(X), y)
    imp = clf_full.feature_importances_ * 100
    order = np.argsort(imp)

    plt.figure(figsize=(8.0, 4.8), dpi=180)
    bars = plt.barh([feat_labels[i] for i in order], imp[order], color="#1e40af", height=0.62)
    plt.title("Importância dos Indicadores Brutos na Classificação (Random Forest)", fontsize=10, fontweight="bold")
    plt.xlabel("Importância Relativa (%)", fontsize=9)
    plt.grid(True, axis="x", linestyle="--", alpha=0.35)
    for b in bars:
        w = b.get_width()
        plt.text(w + 0.3, b.get_y() + b.get_height() / 2, f"{w:.1f}%", va="center", fontsize=8)
    plt.tight_layout()
    plt.savefig(PLOTS_DIR / "feature_importance.png")
    plt.close()

    cls_rep = classification_report(y_true_all, y_pred_all, labels=[1, 2, 3, 4, 5], output_dict=True, zero_division=0)
    feat_rank = [
        {"feature": feat_labels[i], "importance_pct": round(float(imp[i]), 2)}
        for i in order[::-1]
    ]

    report = {
        "n_evaluated": int(len(df)),
        "n_complete_3_dims": int(len(df_complete)),
        "spearman_correlation": corr_df.to_dict(),
        "clustering": {
            "k_selected": k_opt,
            "silhouette_by_k": sil_by_k,
            "pca_variance_explained_pct": [round(float(v), 2) for v in var_exp],
            "cluster_counts": df_complete["cluster_label"].value_counts().to_dict(),
            "centroids": [
                {
                    "cluster": used_labels[i],
                    "ensino": round(float(centroids.loc[i, "ensino"]), 2),
                    "pesquisa": round(float(centroids.loc[i, "pesquisa"]), 2),
                    "extensao": round(float(centroids.loc[i, "extensao"]), 2),
                }
                for i in range(k_opt)
            ],
        },
        "cross_validation": {
            "strategy": "StratifiedKFold (k=5, zero data leakage)",
            "mean_accuracy_pct": round(mean_acc, 2),
            "std_accuracy_pct": round(std_acc, 2),
            "mean_weighted_f1_pct": round(mean_f1, 2),
            "std_weighted_f1_pct": round(std_f1, 2),
            "fold_accuracies_pct": [round(float(a * 100), 2) for a in fold_acc],
            "feature_importance": feat_rank,
            "classification_report": cls_rep,
        },
    }
    OUT_JSON.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"5-Fold CV Accuracy: {mean_acc:.2f}% +- {std_acc:.2f}% | Weighted F1: {mean_f1:.2f}%")
    print(f"K-Means Silhouette (k={k_opt}): {sil_by_k[str(k_opt)]} | PCA 2D var: {sum(var_exp):.1f}%")
    print("Relatório salvo em:", OUT_JSON)


if __name__ == "__main__":
    main()
