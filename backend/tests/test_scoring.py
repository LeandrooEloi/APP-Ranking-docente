import pandas as pd
import pytest

from app.core.methodology import stars_for
from app.services.scoring import combine, extension_points, percentile_score, research_points, teaching_scores


def test_combine_full_weights():
    final, partial = combine(10, 5, 0)
    assert final == pytest.approx(10 * 0.4 + 5 * 0.4 + 0 * 0.2)
    assert partial is False


def test_combine_partial_renormalizes_example_from_spec():
    final, partial = combine(9, 8, None)
    assert final == pytest.approx(8.5)
    assert partial is True


def test_combine_single_dimension_and_none():
    assert combine(None, 7, None) == (7.0, True)
    assert combine(None, None, None) is None


@pytest.mark.parametrize("score,stars", [(10, 5), (9.0, 5), (8.99, 4), (8.0, 4), (7.5, 3), (7.0, 3),
                                         (6.99, 2), (5.0, 2), (4.9, 1), (0, 1)])
def test_stars(score, stars):
    assert stars_for(score) == stars


def test_percentile_bounds_and_ties():
    s = percentile_score(pd.Series([0, 0, 5, 10], index=[1, 2, 3, 4]))
    assert s[4] == 10.0
    assert s[1] == s[2]
    assert 0 < s.min() <= s.max() <= 10


def test_teaching_weights_by_students_and_shrinks():
    ev = pd.DataFrame({
        "teacher_id": [1, 2, 3, 3], "year": [2025] * 4, "period": [1] * 4,
        "students_count": [2, 200, 100, 100],
        "professional_posture": [10.0, 8.0, 9.0, 9.0], "professional_performance": [10.0, 8.0, 9.0, 9.0]})
    score, mu = teaching_scores(ev)
    # docente 1 (2 alunos, nota 10) é puxado para a média; docente 2 (200 alunos) fica perto de 8
    assert score[1] < 10 and score[1] > mu
    assert abs(score[2] - 8.0) < 0.2
    assert score.between(0, 10).all()


def test_teaching_recent_semesters_weigh_more():
    ev = pd.DataFrame({
        "teacher_id": [1, 1, 2, 2], "year": [2015, 2025, 2015, 2025], "period": [1] * 4,
        "students_count": [50] * 4,
        "professional_posture": [10.0, 6.0, 6.0, 10.0], "professional_performance": [10.0, 6.0, 6.0, 10.0]})
    score, _ = teaching_scores(ev)
    assert score[2] > score[1]


def test_research_and_extension_points():
    ri = pd.DataFrame({"teacher_id": [1, 1, 2], "indicator_type": ["revista_a1", "livro_publicado", "revista_c"],
                       "quantity": [2, 1, 4]})
    pts = research_points(ri)
    assert pts[1] == pytest.approx(2 * 10 + 8)
    assert pts[2] == pytest.approx(4 * 0.5)
    ei = pd.DataFrame({"teacher_id": [1, 1], "year": [2026, 2016], "activity_points": [1.0, 1.0],
                       "product_count": [0, 0]})
    assert extension_points(ei, ref_year=2026)[1] == pytest.approx(1.0 + 0.25)
