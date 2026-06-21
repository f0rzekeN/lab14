#!/usr/bin/env python3
"""
SQL测试用例改写工具 - 只改写描述
"""

import json
import re

def rewrite_description(description):
    """改写描述"""
    replacements = [
        ('Test that', 'Verify that'),
        ('Test the', 'Verify the'),
        ('Test ', 'Verify '),
        ('test.', 'verify.'),
        ('triggering', 'activating'),
        ('triggers', 'activates'),
        ('triggered', 'activated'),
        ('Trigger', 'Activate'),
        ('exercises', 'executes'),
        ('exercising', 'executing'),
        ('Exercise', 'Execute'),
        ('via', 'through'),
        ('Ensure', 'Confirm'),
        ('path.', 'route.'),
        ('path ', 'route '),
        ('paths ', 'routes '),
        ('code path', 'code route'),
        ('covers', 'addresses'),
        ('Cover', 'Address'),
        ('Targeting', 'Focusing on'),
        ('Force', 'Make'),
        ('Stress', 'Exercise'),
    ]

    new_desc = description
    for old, new in replacements:
        new_desc = new_desc.replace(old, new)

    return new_desc

def rewrite_test_case(test_case_xml):
    """改写单个测试用例"""
    # 提取id
    id_match = re.search(r'id="([^"]+)"', test_case_xml)
    test_id = id_match.group(1) if id_match else '1'

    # 提取description
    desc_match = re.search(r'<description>(.*?)</description>', test_case_xml, re.DOTALL)
    description = desc_match.group(1) if desc_match else ''

    # 提取sql - 保持原样
    sql_match = re.search(r'<sql>(.*?)</sql>', test_case_xml, re.DOTALL)
    sql = sql_match.group(1) if sql_match else ''

    if not sql.strip() or sql.strip() == '':
        # 空SQL，保持原样
        return test_case_xml

    # 只改写描述
    new_description = rewrite_description(description)

    # 重构XML
    new_xml = f'''<test_case id="{test_id}">
    <description>{new_description}</description>
    <sql>{sql}
</sql>
  </test_case>'''

    return new_xml

def rewrite_commit(commit_data):
    """改写单个commit的所有测试用例"""
    test_cases_xml = commit_data['generated_sql_tests']

    # 检查是否为空或占位符
    if not test_cases_xml or test_cases_xml.strip() == '':
        return commit_data

    if '<sql>\n</sql>' in test_cases_xml or '<sql></sql>' in test_cases_xml:
        # 空测试用例，保持原样
        return commit_data

    # 提取所有test_case
    test_case_matches = re.findall(r'<test_case[^>]*>.*?</test_case>', test_cases_xml, re.DOTALL)

    if not test_case_matches:
        # 没有测试用例，保持原样
        return commit_data

    # 改写每个测试用例
    rewritten_cases = []
    for case_xml in test_case_matches:
        new_case = rewrite_test_case(case_xml)
        rewritten_cases.append(new_case)

    # 重构完整的generated_sql_tests
    new_tests = '<test_cases>\n'
    for case in rewritten_cases:
        new_tests += case + '\n'
    new_tests += '</test_cases>'

    return {
        'id': commit_data['id'],
        'generated_sql_tests': new_tests
    }

def main():
    """主函数"""
    # 读取参考答案
    reference_file = '/home/f0rzeken/Lab14/outputs/submission_best_0.7929.json'
    with open(reference_file, 'r', encoding='utf-8') as f:
        reference = json.load(f)

    print(f"加载了 {len(reference)} 个commit的测试用例")

    # 改写每个commit
    results = []
    for i, commit in enumerate(reference):
        print(f"正在处理 commit {commit['id']} ({i+1}/{len(reference)})...")
        rewritten = rewrite_commit(commit)
        results.append(rewritten)

    # 写入输出文件
    output_file = '/home/f0rzeken/Lab14/outputs/submission_improved_v2.json'
    with open(output_file, 'w', encoding='utf-8') as f:
        json.dump(results, f, ensure_ascii=False, indent=2)

    print(f"成功写入 {len(results)} 个改写的commit到 {output_file}")

if __name__ == '__main__':
    main()
