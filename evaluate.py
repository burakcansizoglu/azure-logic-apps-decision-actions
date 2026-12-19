#!/usr/bin/env python3
"""Evaluate routing coverage and errors against locally labelled draft run results."""

import argparse
import json
import math
from pathlib import Path


REVIEW = 'Needs review'


def unit_interval(value):
    try:
        number = float(value)
    except (TypeError, ValueError) as error:
        raise ValueError(f'Expected a number on [0, 1], got {value!r}') from error
    if isinstance(value, bool) or not math.isfinite(number) or not 0 <= number <= 1:
        raise ValueError(f'Expected a number on [0, 1], got {value!r}')
    return number


def score_cases(fixtures, results, threshold):
    labelled = {case['id']: case['expected'] for case in fixtures}
    labels = set(labelled.values())
    predictions = {row['id']: row for row in results}
    if (len(labelled) != len(fixtures) or len(predictions) != len(results)
            or set(labelled) != set(predictions) or not labelled):
        raise ValueError('Provide exactly one observed result for each labelled fixture')

    auto_routes = wrong_routes = expected_reviews = 0
    for case_id, expected in labelled.items():
        prediction = predictions[case_id]
        choice = prediction['choice']
        if choice not in labels:
            raise ValueError(f'Unknown label for {case_id}: {choice!r}')
        confidence = unit_interval(prediction['confidence'])
        route = choice if confidence >= threshold else REVIEW
        if route == REVIEW:
            expected_reviews += expected == REVIEW
        else:
            auto_routes += 1
            wrong_routes += expected != route

    return {
        'threshold': threshold,
        'fixtures': len(fixtures),
        'auto_routes': auto_routes,
        'wrong_auto_routes': wrong_routes,
        'review_routes': len(fixtures) - auto_routes,
        'correct_reviews': expected_reviews,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('results', type=Path, help='JSON array of id, choice, confidence from draft run history')
    parser.add_argument('--fixtures', default=Path(__file__).with_name('fixtures.json'), type=Path)
    parser.add_argument('--threshold', type=unit_interval, nargs='+', default=[0.6, 0.8, 0.9])
    args = parser.parse_args()
    fixtures = json.loads(args.fixtures.read_text(encoding='utf-8'))
    results = json.loads(args.results.read_text(encoding='utf-8'))
    print(json.dumps([score_cases(fixtures, results, value) for value in args.threshold], indent=2))


if __name__ == '__main__':
    main()
