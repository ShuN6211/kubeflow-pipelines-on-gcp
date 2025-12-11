from kfp import dsl

PIPELINE_NAME = "hello-world"


@dsl.component(base_image="python:3.12-slim")
def hello_world(text: str = "World") -> str:
    """A simple component that returns a greeting message."""
    return f"Hello, {text}!"


@dsl.pipeline(name=PIPELINE_NAME, description="A simple hello world pipeline.")
def pipeline_func(text: str = "World") -> str:
    """A simple pipeline that uses the hello_world component."""
    task = hello_world(text=text)
    return task.output
