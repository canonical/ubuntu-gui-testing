# ubuntu-gui-testing
GUI Testing on Ubuntu

## Pre-requisite Knowledge

The tests in this repository are all written using Robot Framework, and executed using Yarf.

Here's the yarf [documentation](https://canonical-yarf.readthedocs-hosted.com/).

Here's the yarf [repository](https://github.com/canonical/yarf/).

## Repository Structure

Under `common`, there exists `common.resource`. A resource file is a Robot Framework file wherein you can define functions that'll be used in `.robot` files.
 
`.robot` files are the "scripts" which make up an individual test case. They "import" `.resource` files.

Each directory under `tests` corresponds to an application - the name should be the same as the deb/snap package which provides the application.

Under each application directory, there should be `$test_case` directories, containing at least a `$test_case.robot` file, which provides the script to run the actual test case. In this `$test_case` directory, there should also exist any templates that are used *only for that test case*.

Under each application directory, outside of the test case directories, there should be the following subdirectories:
```
- generic  # for templates used in more than one $test_case
- common  # a symlink to the common directory at the root of the repo
```

Under each application directory, there should be an `$application.resource` file - full of functions used by the various `$test_case`'s for that application.

For more information on the semantics of setting up your test case, please see Robot Framework documentation.

## Writing Your Own Test Case

First, create a directory for your `$application`, if it doesn't already exist, with:
```
./scripts/new-application-test-suite-setup.sh $application
```

Congrats! Your test suites are now bootstrapped.

## Running Tests

Tests are executed via the [runner](runner/). See the [runner README](runner/README.md) for usage instructions.
