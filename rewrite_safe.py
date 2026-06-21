#!/usr/bin/env python3
"""
SQL测试用例改写工具 - 安全版
只改写注释、描述和SQL格式，不改变对象名以确保覆盖率
"""

import json
import re
import random

# 设置随机种子
random.seed(45)

class SafeRewriter:
    """安全改写器 - 只改写安全部分"""

    def __init__(self):
        pass

    def rewrite_description(self, description):
        """改写描述 - 保守地替换一些词"""
        # 保守的替换列表 - 顺序很重要，更具体的先匹配
        replacements = [
            ('Test that', 'Verify that'),
            ('Test that', 'Verify that'),  # 确保匹配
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
        ]

        new_desc = description
        for old, new in replacements:
            # 只替换完整单词，避免破坏技术术语
            if ' ' in old or old.endswith('.'):
                # 对于带空格或标点的，直接替换
                new_desc = new_desc.replace(old, new)
            else:
                # 对于单个词，使用单词边界
                pattern = r'(?<!\w)' + re.escape(old) + r'(?!\w)'
                new_desc = re.sub(pattern, new, new_desc, flags=re.IGNORECASE)

        return new_desc

    def rewrite_sql(self, sql):
        """改写SQL - 只改注释和格式"""
        if not sql or sql.strip() == '':
            return sql

        lines = []
        for line in sql.split('\n'):
            # 改写注释标记
            if '-- Setup' in line:
                line = line.replace('-- Setup', '-- === Initialization ===')
            elif '-- Execution' in line:
                line = line.replace('-- Execution', '-- === Main Test ===')
            elif '-- Teardown' in line:
                line = line.replace('-- Teardown', '-- === Cleanup ===')
            elif '-- Session' in line:
                line = re.sub(r'-- Session (\d+):', r'-- === Transaction Block \1 ===', line)
            elif line.strip().startswith('--') and 'Session' not in line:
                # 其他注释保持不变或添加空格变化
                pass

            lines.append(line)

        return '\n'.join(lines)

def rewrite_test_case(test_case_xml, commit_id):
    """改写单个测试用例"""
    rewriter = SafeRewriter()

    # 提取id
    id_match = re.search(r'id="([^"]+)"', test_case_xml)
    test_id = id_match.group(1) if id_match else '1'

    # 提取description
    desc_match = re.search(r'<description>(.*?)</description>', test_case_xml, re.DOTALL)
    description = desc_match.group(1) if desc_match else ''

    # 提取sql
    sql_match = re.search(r'<sql>(.*?)</sql>', test_case_xml, re.DOTALL)
    sql = sql_match.group(1) if sql_match else ''

    if not sql.strip() or sql.strip() == '':
        # 空SQL，保持原样
        return test_case_xml

    # 改写描述
    new_description = rewriter.rewrite_description(description)

    # 改写SQL（只改注释）
    new_sql = rewriter.rewrite_sql(sql)

    # 重构XML
    new_xml = f'''<test_case id="{test_id}">
    <description>{new_description}</description>
    <sql>{new_sql}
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
        new_case = rewrite_test_case(case_xml, commit_data['id'])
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

    # 统计信息
    total_cases = 0
    empty_cases = 0
    for r in results:
        cases = r['generated_sql_tests'].count('<test_case')
        total_cases += cases
        if '<sql>\n</sql>' in r['generated_sql_tests']:
            empty_cases += 1

    print(f"统计: {total_cases} 个测试用例, {empty_cases} 个commit包含空SQL")

if __name__ == '__main__':
    main()
